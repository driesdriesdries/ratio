import AppKit
import ApplicationServices

/// Moves and resizes the frontmost window through the Accessibility API.
///
/// Coordinates: the Accessibility API uses a top-left origin anchored to the
/// primary screen, while NSScreen uses a bottom-left origin. Everything here
/// works in Accessibility (top-left) space.
final class WindowMover {
    static let shared = WindowMover()

    private struct LastMove {
        let window: AXUIElement
        let side: Side
        let index: Int
        let frame: CGRect
    }

    private var last: LastMove?

    // MARK: Permission

    var isTrusted: Bool { AXIsProcessTrusted() }

    func requestTrust() {
        let key = kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String
        AXIsProcessTrustedWithOptions([key: true] as CFDictionary)
    }

    /// Without access every move fails silently, so ask instead of beeping.
    private func ensureTrusted() -> Bool {
        if isTrusted { return true }
        requestTrust()
        return false
    }

    func openAccessibilitySettings() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") {
            NSWorkspace.shared.open(url)
        }
    }

    // MARK: Actions

    /// Shortcut behaviour: the first press uses the first ratio. Pressing again
    /// on the same window, untouched since, steps to the next ratio.
    func cycle(_ side: Side, ratios: [Ratio]) {
        guard ensureTrusted() else { return }
        guard !ratios.isEmpty, let window = focusedWindow() else { return NSSound.beep() }
        var index = 0
        if let last, last.side == side, CFEqual(last.window, window),
           let current = frame(of: window), current.isClose(to: last.frame) {
            index = (last.index + 1) % ratios.count
        }
        apply(ratios[index], side: side, to: window, index: index)
    }

    /// Menu behaviour: apply one exact ratio.
    func place(_ side: Side, ratio: Ratio, ratios: [Ratio]) {
        guard ensureTrusted() else { return }
        guard let window = focusedWindow() else { return NSSound.beep() }
        apply(ratio, side: side, to: window, index: ratios.firstIndex(of: ratio) ?? 0)
    }

    /// Tile the two front windows on the current screen: the one further left
    /// gets `leftPercent`, the other gets the rest. With only one window, it
    /// just goes left.
    func tile(leftPercent: Int) {
        guard ensureTrusted() else { return }
        guard let front = focusedWindow(), let frontFrame = frame(of: front),
              let area = visibleArea(containing: frontFrame) else { return NSSound.beep() }
        let leftRatio = Ratio(percent: leftPercent)
        let rightRatio = Ratio(percent: 100 - leftPercent)

        guard let (other, otherFrame) = nextWindow(behind: front, on: area) else {
            setFrame(Layout.frame(in: area, side: .left, ratio: leftRatio), of: front)
            last = nil
            return
        }
        // On a tie (e.g. both maximized) the active window goes left.
        let frontIsLeft = frontFrame.midX <= otherFrame.midX
        let (leftWindow, rightWindow) = frontIsLeft ? (front, other) : (other, front)
        setFrame(Layout.frame(in: area, side: .left, ratio: leftRatio), of: leftWindow)
        setFrame(Layout.frame(in: area, side: .right, ratio: rightRatio), of: rightWindow)
        last = nil
    }

    /// Make the front window fill its screen's usable area. Not macOS full
    /// screen: the window stays on the desktop with the menu bar and Dock.
    func fill() {
        guard ensureTrusted() else { return }
        guard let window = focusedWindow(), let current = frame(of: window),
              let area = visibleArea(containing: current) else { return NSSound.beep() }
        setFrame(area, of: window)
        last = nil
    }

    /// Move the front window to the next (`step` 1) or previous (-1) display,
    /// keeping where it sits and how big it is relative to the screen, so a
    /// left 40% window lands as left 40%. Displays are ordered left to right;
    /// the last wraps to the first.
    func moveToDisplay(_ step: Int) {
        guard ensureTrusted() else { return }
        guard let window = focusedWindow(), let current = frame(of: window),
              let source = visibleArea(containing: current) else { return NSSound.beep() }
        let areas = displayAreas()
        guard areas.count > 1, let from = areas.firstIndex(of: source) else { return NSSound.beep() }
        let target = areas[((from + step) % areas.count + areas.count) % areas.count]

        func scale(_ v: CGFloat, _ from0: CGFloat, _ fromLen: CGFloat, _ to0: CGFloat, _ toLen: CGFloat) -> CGFloat {
            (to0 + (v - from0) / fromLen * toLen).rounded()
        }
        let x = scale(current.minX, source.minX, source.width, target.minX, target.width)
        let y = scale(current.minY, source.minY, source.height, target.minY, target.height)
        let maxX = scale(current.maxX, source.minX, source.width, target.minX, target.width)
        let maxY = scale(current.maxY, source.minY, source.height, target.minY, target.height)
        let moved = CGRect(x: x, y: y, width: maxX - x, height: maxY - y)
        setFrame(moved, of: window)
        // Keep ⌃⌥⇧←/→ cycling from where the window is now.
        if let last, CFEqual(last.window, window) {
            self.last = LastMove(window: window, side: last.side, index: last.index, frame: frame(of: window) ?? moved)
        }
    }

    private func apply(_ ratio: Ratio, side: Side, to window: AXUIElement, index: Int) {
        guard let current = frame(of: window), let area = visibleArea(containing: current) else {
            return NSSound.beep()
        }
        let target = Layout.frame(in: area, side: side, ratio: ratio)
        setFrame(target, of: window)
        // Read back: some apps (Terminal, editors) snap to their own size steps.
        last = LastMove(window: window, side: side, index: index, frame: frame(of: window) ?? target)
    }

    // MARK: Accessibility plumbing

    private func focusedWindow() -> AXUIElement? {
        guard let app = NSWorkspace.shared.frontmostApplication else { return nil }
        let axApp = AXUIElementCreateApplication(app.processIdentifier)
        var value: CFTypeRef?
        guard AXUIElementCopyAttributeValue(axApp, kAXFocusedWindowAttribute as CFString, &value) == .success,
              let value, CFGetTypeID(value) == AXUIElementGetTypeID() else { return nil }
        return (value as! AXUIElement)
    }

    /// The next normal window down the stacking order (front to back) that is
    /// on the given screen area, skipping `front`. CGWindowList gives the order
    /// and bounds (no Screen Recording permission needed for these); the
    /// window is then matched to its Accessibility element by frame.
    private func nextWindow(behind front: AXUIElement, on area: CGRect) -> (AXUIElement, CGRect)? {
        guard let list = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID)
                as? [[String: Any]] else { return nil }
        let ownPID = ProcessInfo.processInfo.processIdentifier
        for info in list {
            guard (info[kCGWindowLayer as String] as? Int) == 0,
                  let pid = info[kCGWindowOwnerPID as String] as? pid_t, pid != ownPID,
                  (info[kCGWindowAlpha as String] as? Double ?? 1) > 0,
                  let boundsDict = info[kCGWindowBounds as String] as? NSDictionary,
                  let bounds = CGRect(dictionaryRepresentation: boundsDict),
                  bounds.width > 100, bounds.height > 100,
                  bounds.intersection(area).area > bounds.area / 2,
                  let window = axWindow(pid: pid, matching: bounds),
                  !CFEqual(window, front) else { continue }
            return (window, frame(of: window) ?? bounds)
        }
        return nil
    }

    private func axWindow(pid: pid_t, matching bounds: CGRect) -> AXUIElement? {
        let app = AXUIElementCreateApplication(pid)
        var value: CFTypeRef?
        guard AXUIElementCopyAttributeValue(app, kAXWindowsAttribute as CFString, &value) == .success,
              let windows = value as? [AXUIElement] else { return nil }
        return windows.first { frame(of: $0)?.isClose(to: bounds, tolerance: 2) == true }
    }

    private func frame(of window: AXUIElement) -> CGRect? {
        var posRef: CFTypeRef?
        var sizeRef: CFTypeRef?
        guard AXUIElementCopyAttributeValue(window, kAXPositionAttribute as CFString, &posRef) == .success,
              AXUIElementCopyAttributeValue(window, kAXSizeAttribute as CFString, &sizeRef) == .success,
              let posRef, let sizeRef else { return nil }
        var origin = CGPoint.zero
        var size = CGSize.zero
        AXValueGetValue(posRef as! AXValue, .cgPoint, &origin)
        AXValueGetValue(sizeRef as! AXValue, .cgSize, &size)
        return CGRect(origin: origin, size: size)
    }

    private func setFrame(_ rect: CGRect, of window: AXUIElement) {
        var origin = rect.origin
        var size = rect.size
        guard let pos = AXValueCreate(.cgPoint, &origin), let sz = AXValueCreate(.cgSize, &size) else { return }
        // Size, then position, then size again: a window moving to a smaller
        // or different screen can otherwise be clamped by its old bounds.
        AXUIElementSetAttributeValue(window, kAXSizeAttribute as CFString, sz)
        AXUIElementSetAttributeValue(window, kAXPositionAttribute as CFString, pos)
        AXUIElementSetAttributeValue(window, kAXSizeAttribute as CFString, sz)
    }

    /// The visible area (minus menu bar and Dock) of the screen holding most of
    /// the window, converted to Accessibility coordinates.
    private func visibleArea(containing window: CGRect) -> CGRect? {
        guard let toAX = axConverter() else { return nil }
        let best = NSScreen.screens.max { a, b in
            toAX(a.frame).intersection(window).area < toAX(b.frame).intersection(window).area
        }
        return best.map { toAX($0.visibleFrame) }
    }

    /// Every display's usable area in AX coordinates, left to right.
    private func displayAreas() -> [CGRect] {
        guard let toAX = axConverter() else { return [] }
        return NSScreen.screens
            .sorted { ($0.frame.minX, $0.frame.minY) < ($1.frame.minX, $1.frame.minY) }
            .map { toAX($0.visibleFrame) }
    }

    /// NSScreen (bottom-left origin) to AX (top-left origin on the primary screen).
    private func axConverter() -> ((CGRect) -> CGRect)? {
        guard let primary = NSScreen.screens.first else { return nil }
        let height = primary.frame.height
        return { r in CGRect(x: r.minX, y: height - r.maxY, width: r.width, height: r.height) }
    }
}

private extension CGRect {
    var area: CGFloat { isNull ? 0 : width * height }

    func isClose(to other: CGRect, tolerance: CGFloat = 4) -> Bool {
        abs(minX - other.minX) <= tolerance && abs(minY - other.minY) <= tolerance
            && abs(width - other.width) <= tolerance && abs(height - other.height) <= tolerance
    }
}

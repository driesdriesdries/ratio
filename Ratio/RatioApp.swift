import SwiftUI

@main
struct RatioApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var delegate
    @StateObject private var store = RatioStore.shared

    var body: some Scene {
        MenuBarExtra {
            MenuContent(store: store)
        } label: {
            Image(nsImage: MenuBarIcon.image)
        }
        .menuBarExtraStyle(.menu)

        Window("Ratio Settings", id: "settings") {
            SettingsView(store: store)
        }
        .windowResizability(.contentSize)
    }
}

/// The menu bar icon in shocking pink with a white outline, so Dries's own apps (Ratio, Pastrami, Encore)
/// stand out from the rest of the menu bar. Not a template image, so macOS
/// leaves the colour alone.
enum MenuBarIcon {
    static let pink = NSColor(srgbRed: 0xFC / 255.0, green: 0x0F / 255.0, blue: 0xC0 / 255.0, alpha: 1) // shocking pink #FC0FC0

    /// The symbol in pink, with a 1 pt white outline made by drawing a white
    /// copy around it in eight directions first.
    static let image: NSImage = {
        func symbol(_ color: NSColor) -> NSImage {
            let config = NSImage.SymbolConfiguration(pointSize: 14, weight: .regular)
                .applying(NSImage.SymbolConfiguration(paletteColors: [color]))
            return NSImage(systemSymbolName: "aspectratio", accessibilityDescription: "Ratio")!
                .withSymbolConfiguration(config)!
        }
        let pinkSymbol = symbol(pink)
        let whiteSymbol = symbol(.white)
        let pad: CGFloat = 1
        let size = NSSize(width: pinkSymbol.size.width + pad * 2, height: pinkSymbol.size.height + pad * 2)
        let image = NSImage(size: size, flipped: false) { _ in
            let base = NSRect(origin: NSPoint(x: pad, y: pad), size: pinkSymbol.size)
            let d = pad, e = pad * 0.7
            for (dx, dy) in [(d, 0), (-d, 0), (0, d), (0, -d), (e, e), (e, -e), (-e, e), (-e, -e)] {
                whiteSymbol.draw(in: base.offsetBy(dx: dx, dy: dy))
            }
            pinkSymbol.draw(in: base)
            return true
        }
        image.isTemplate = false
        image.accessibilityDescription = "Ratio"
        return image
    }()
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        let mover = WindowMover.shared
        if !mover.isTrusted { mover.requestTrust() }
        RatioStore.shared.registerShortcuts()
    }
}

private struct MenuContent: View {
    @ObservedObject var store: RatioStore
    @Environment(\.openWindow) private var openWindow

    var body: some View {
        if !WindowMover.shared.isTrusted {
            Button("Grant Accessibility access…") { WindowMover.shared.openAccessibilitySettings() }
            Divider()
        }
        if !store.conflicts.isEmpty {
            Text("Some shortcuts are taken by another app. See Settings.")
            Divider()
        }

        ForEach(Side.allCases, id: \.self) { side in
            Section(side.label) {
                ForEach(store.ratios) { ratio in
                    Button(title(.place(side, percent: ratio.percent))) {
                        WindowMover.shared.place(side, ratio: ratio, ratios: store.ratios)
                    }
                }
            }
        }
        Section("Two windows") {
            ForEach(store.ratios) { ratio in
                Button(title(.tile(leftPercent: ratio.percent))) {
                    WindowMover.shared.tile(leftPercent: ratio.percent)
                }
            }
        }

        Button(title(.fill)) { WindowMover.shared.fill() }

        Section("Displays") {
            Button(title(.display(step: 1))) { WindowMover.shared.moveToDisplay(1) }
            Button(title(.display(step: -1))) { WindowMover.shared.moveToDisplay(-1) }
        }

        Divider()
        Button("Settings…") {
            openWindow(id: "settings")
            NSApp.activate(ignoringOtherApps: true)
        }
        .keyboardShortcut(",")
        Button("Quit Ratio") { NSApp.terminate(nil) }
            .keyboardShortcut("q")
    }

    /// "Left 40%", plus its shortcut when one is set, e.g. "Left 40%   ⌃⌥←".
    private func title(_ action: ShortcutAction) -> String {
        guard let combo = store.shortcuts.first(where: { $0.action == action && $0.combo.isSet })?.combo
        else { return action.label }
        return "\(action.label)    \(combo.display)"
    }
}

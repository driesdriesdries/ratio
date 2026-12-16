import AppKit
import Carbon.HIToolbox

/// A key plus modifiers, in Carbon terms so it can be registered directly.
struct KeyCombo: Codable, Hashable {
    var keyCode: UInt32
    var modifiers: UInt32
    /// What the key prints as, captured when recorded (layout-aware).
    var key: String

    /// A usable shortcut needs ⌃, ⌥ or ⌘, so it never steals normal typing.
    var isSet: Bool {
        !key.isEmpty && modifiers & UInt32(controlKey | optionKey | cmdKey) != 0
    }

    var display: String {
        guard isSet else { return "Record shortcut" }
        var s = ""
        if modifiers & UInt32(controlKey) != 0 { s += "⌃" }
        if modifiers & UInt32(optionKey) != 0 { s += "⌥" }
        if modifiers & UInt32(shiftKey) != 0 { s += "⇧" }
        if modifiers & UInt32(cmdKey) != 0 { s += "⌘" }
        return s + key
    }

    static func carbonModifiers(_ flags: NSEvent.ModifierFlags) -> UInt32 {
        var m: UInt32 = 0
        if flags.contains(.control) { m |= UInt32(controlKey) }
        if flags.contains(.option) { m |= UInt32(optionKey) }
        if flags.contains(.shift) { m |= UInt32(shiftKey) }
        if flags.contains(.command) { m |= UInt32(cmdKey) }
        return m
    }

    private static let specialKeys: [Int: String] = [
        kVK_LeftArrow: "←", kVK_RightArrow: "→", kVK_UpArrow: "↑", kVK_DownArrow: "↓",
        kVK_Return: "↩", kVK_Space: "Space", kVK_Tab: "⇥", kVK_Delete: "⌫",
        kVK_ForwardDelete: "⌦", kVK_Escape: "⎋", kVK_Home: "↖", kVK_End: "↘",
        kVK_PageUp: "⇞", kVK_PageDown: "⇟",
        kVK_F1: "F1", kVK_F2: "F2", kVK_F3: "F3", kVK_F4: "F4", kVK_F5: "F5", kVK_F6: "F6",
        kVK_F7: "F7", kVK_F8: "F8", kVK_F9: "F9", kVK_F10: "F10", kVK_F11: "F11", kVK_F12: "F12",
    ]

    static func keyName(for event: NSEvent) -> String {
        if let name = specialKeys[Int(event.keyCode)] { return name }
        return (event.charactersIgnoringModifiers ?? "?").uppercased()
    }

    static func special(_ code: Int, _ modifiers: Int) -> KeyCombo {
        KeyCombo(keyCode: UInt32(code), modifiers: UInt32(modifiers), key: specialKeys[code] ?? "?")
    }
}

/// Global keyboard shortcuts through Carbon's RegisterEventHotKey. This needs no
/// extra permission and never sees other keystrokes.
final class HotKeys {
    static let shared = HotKeys()

    private var handlers: [UInt32: () -> Void] = [:]
    private var refs: [EventHotKeyRef] = []
    private var nextID: UInt32 = 1

    private init() {
        var spec = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        InstallEventHandler(GetApplicationEventTarget(), { _, event, _ in
            var id = EventHotKeyID()
            let status = GetEventParameter(
                event, EventParamName(kEventParamDirectObject), EventParamType(typeEventHotKeyID),
                nil, MemoryLayout<EventHotKeyID>.size, nil, &id)
            guard status == noErr else { return status }
            HotKeys.shared.handlers[id.id]?()
            return noErr
        }, 1, &spec, nil, nil)
    }

    func unregisterAll() {
        refs.forEach { UnregisterEventHotKey($0) }
        refs = []
        handlers = [:]
    }

    /// Returns false when the combination is already taken (by another app or
    /// by an earlier shortcut of ours).
    @discardableResult
    func register(_ combo: KeyCombo, action: @escaping () -> Void) -> Bool {
        let id = EventHotKeyID(signature: OSType(0x5241_5449), id: nextID) // "RATI"
        nextID += 1
        var ref: EventHotKeyRef?
        let status = RegisterEventHotKey(combo.keyCode, combo.modifiers, id, GetApplicationEventTarget(), 0, &ref)
        guard status == noErr, let ref else { return false }
        handlers[id.id] = action
        refs.append(ref)
        return true
    }
}

import Foundation
import ServiceManagement

/// The user's ratios (in cycling order) and shortcuts. Persisted in UserDefaults.
final class RatioStore: ObservableObject {
    static let shared = RatioStore()
    private let ratiosKey = "ratios"
    private let shortcutsKey = "shortcuts"

    @Published var ratios: [Ratio] {
        didSet { UserDefaults.standard.set(ratios.map(\.percent), forKey: ratiosKey) }
    }

    @Published var shortcuts: [Shortcut] {
        didSet {
            if let data = try? JSONEncoder().encode(shortcuts) {
                UserDefaults.standard.set(data, forKey: shortcutsKey)
            }
            registerShortcuts()
        }
    }

    /// Shortcuts that could not be registered because the keys are taken.
    @Published private(set) var conflicts: Set<UUID> = []

    /// Paused while a shortcut is being recorded, so the keys reach the recorder.
    var isRecording = false {
        didSet { registerShortcuts() }
    }

    private init() {
        let savedRatios = UserDefaults.standard.array(forKey: ratiosKey) as? [Int]
        ratios = (savedRatios?.isEmpty == false ? savedRatios! : Ratio.defaults.map(\.percent)).map { Ratio(percent: $0) }

        if let data = UserDefaults.standard.data(forKey: shortcutsKey),
           let saved = try? JSONDecoder().decode([Shortcut].self, from: data) {
            shortcuts = saved
        } else {
            shortcuts = Shortcut.defaults
        }
        migrate()
    }

    /// Give existing users shortcuts added to the defaults after they saved
    /// theirs, once each, unless the keys or the action are already in use.
    private func migrate() {
        let added: [(flag: String, shortcut: Shortcut)] = [
            ("addedTileShortcut", Shortcut.tileDefault),
            ("addedFillShortcut", Shortcut.fillDefault),
            ("addedNextDisplayShortcut", Shortcut.nextDisplayDefault),
            ("addedPreviousDisplayShortcut", Shortcut.previousDisplayDefault),
        ]
        var changed = false
        for (flag, new) in added where !UserDefaults.standard.bool(forKey: flag) {
            UserDefaults.standard.set(true, forKey: flag)
            if !shortcuts.contains(where: { $0.combo == new.combo || $0.action == new.action }) {
                shortcuts.append(new)
                changed = true
            }
        }
        // Save explicitly: didSet may not fire while still inside init.
        if changed, let data = try? JSONEncoder().encode(shortcuts) {
            UserDefaults.standard.set(data, forKey: shortcutsKey)
        }
    }

    // MARK: Shortcuts

    func registerShortcuts() {
        let hotKeys = HotKeys.shared
        hotKeys.unregisterAll()
        guard !isRecording else { return }
        var failed: Set<UUID> = []
        for shortcut in shortcuts {
            // Unset shortcuts (no modifiers) must never grab a bare key.
            guard shortcut.combo.isSet else { continue }
            let action = shortcut.action
            let ok = hotKeys.register(shortcut.combo) { [weak self] in self?.perform(action) }
            if !ok { failed.insert(shortcut.id) }
        }
        if failed != conflicts { conflicts = failed }
    }

    func perform(_ action: ShortcutAction) {
        let mover = WindowMover.shared
        switch action {
        case .cycle(let side):
            mover.cycle(side, ratios: ratios)
        case .place(let side, let percent):
            mover.place(side, ratio: Ratio(percent: percent), ratios: ratios)
        case .tile(let left):
            mover.tile(leftPercent: left)
        case .fill:
            mover.fill()
        case .display(let step):
            mover.moveToDisplay(step)
        }
    }

    func addShortcut() {
        shortcuts.append(Shortcut(
            action: .place(.left, percent: ratios.first?.percent ?? 50),
            combo: KeyCombo(keyCode: 0, modifiers: 0, key: "")))
    }

    func removeShortcut(_ shortcut: Shortcut) {
        shortcuts.removeAll { $0.id == shortcut.id }
    }

    func resetShortcuts() { shortcuts = Shortcut.defaults }

    // MARK: Ratios

    /// Adds a ratio if it is in range and not already listed. Returns false otherwise.
    @discardableResult
    func add(_ percent: Int) -> Bool {
        guard Ratio.allowedRange.contains(percent), !ratios.contains(Ratio(percent: percent)) else { return false }
        ratios.append(Ratio(percent: percent))
        return true
    }

    func remove(_ ratio: Ratio) {
        guard ratios.count > 1 else { return }
        ratios.removeAll { $0 == ratio }
    }

    func move(_ ratio: Ratio, by offset: Int) {
        guard let i = ratios.firstIndex(of: ratio) else { return }
        let j = i + offset
        guard ratios.indices.contains(j) else { return }
        ratios.swapAt(i, j)
    }

    func reset() { ratios = Ratio.defaults }

    // MARK: Launch at login

    var launchAtLogin: Bool {
        get { SMAppService.mainApp.status == .enabled }
        set {
            objectWillChange.send()
            try? newValue ? SMAppService.mainApp.register() : SMAppService.mainApp.unregister()
        }
    }
}

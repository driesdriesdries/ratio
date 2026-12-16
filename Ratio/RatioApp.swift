import SwiftUI

@main
struct RatioApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var delegate
    @StateObject private var store = RatioStore.shared

    var body: some Scene {
        MenuBarExtra {
            MenuContent(store: store)
        } label: {
            Image(systemName: "aspectratio")
        }
        .menuBarExtraStyle(.menu)

        Window("Ratio Settings", id: "settings") {
            SettingsView(store: store)
        }
        .windowResizability(.contentSize)
    }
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

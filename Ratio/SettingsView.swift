import SwiftUI

struct SettingsView: View {
    @ObservedObject var store: RatioStore
    @State private var newPercent = 70
    @State private var error: String?

    var body: some View {
        Form {
            shortcutsSection
            ratiosSection

            Section("Add a ratio") {
                HStack {
                    Stepper(value: $newPercent, in: Ratio.allowedRange) {
                        Text("\(newPercent)% / \(100 - newPercent)%").monospacedDigit()
                    }
                    Button("Add") {
                        error = store.add(newPercent) ? nil : "\(newPercent)% is already in the list."
                    }
                }
                if let error { Text(error).foregroundStyle(.red) }
            }

            Section {
                Toggle("Open at login", isOn: Binding(
                    get: { store.launchAtLogin },
                    set: { store.launchAtLogin = $0 }))
                HStack {
                    Button("Reset ratios") { store.reset() }
                    Button("Reset shortcuts") { store.resetShortcuts() }
                }
            }
        }
        .formStyle(.grouped)
        .frame(width: 440)
        .fixedSize(horizontal: false, vertical: true)
    }

    // MARK: Shortcuts

    private var shortcutsSection: some View {
        Section {
            ForEach($store.shortcuts) { $shortcut in
                HStack {
                    Picker("Action", selection: $shortcut.action) {
                        ForEach(actionChoices(including: shortcut.action), id: \.self) { action in
                            Text(action.label).tag(action)
                        }
                    }
                    .labelsHidden()
                    .frame(width: 150)

                    Spacer()

                    if store.conflicts.contains(shortcut.id) {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .foregroundStyle(.orange)
                            .help("Another app already uses this shortcut. Quit it or pick other keys.")
                    }
                    ShortcutRecorder(combo: $shortcut.combo) { store.isRecording = $0 }
                    Button(role: .destructive) { store.removeShortcut(shortcut) } label: {
                        Image(systemName: "minus.circle")
                    }
                    .buttonStyle(.borderless)
                }
            }
            Button("Add shortcut") { store.addShortcut() }
        } header: {
            Text("Shortcuts")
        } footer: {
            Text("Click a shortcut, then press the new keys. Use at least one of ⌃, ⌥ or ⌘. Esc cancels.")
                .foregroundStyle(.secondary)
        }
    }

    /// Cycle actions, then Left/Right and Split for every ratio, then Fill
    /// screen. Keeps the current choice
    /// even if its ratio was removed from the list.
    private func actionChoices(including current: ShortcutAction) -> [ShortcutAction] {
        var choices: [ShortcutAction] = [.cycle(.left), .cycle(.right)]
        for side in Side.allCases {
            choices += store.ratios.map { .place(side, percent: $0.percent) }
        }
        choices += store.ratios.map { .tile(leftPercent: $0.percent) }
        choices += [.fill, .display(step: 1), .display(step: -1)]
        if !choices.contains(current) { choices.append(current) }
        return choices
    }

    // MARK: Ratios

    private var ratiosSection: some View {
        Section {
            ForEach(Array(store.ratios.enumerated()), id: \.element) { index, ratio in
                HStack {
                    SplitPreview(fraction: ratio.fraction)
                    Text("\(ratio.label) / \(100 - ratio.percent)%")
                        .monospacedDigit()
                    Spacer()
                    Button { store.move(ratio, by: -1) } label: { Image(systemName: "chevron.up") }
                        .disabled(index == 0)
                    Button { store.move(ratio, by: 1) } label: { Image(systemName: "chevron.down") }
                        .disabled(index == store.ratios.count - 1)
                    Button(role: .destructive) { store.remove(ratio) } label: { Image(systemName: "minus.circle") }
                        .disabled(store.ratios.count == 1)
                }
                .buttonStyle(.borderless)
            }
        } header: {
            Text("Ratios")
        } footer: {
            Text("The cycle shortcuts step down this list, starting at the top.")
                .foregroundStyle(.secondary)
        }
    }
}

/// Click, then press a key combination to record it.
private struct ShortcutRecorder: View {
    @Binding var combo: KeyCombo
    var onRecordingChange: (Bool) -> Void
    @State private var monitor: Any?

    private var isRecording: Bool { monitor != nil }

    var body: some View {
        Button(isRecording ? "Press keys…" : combo.display) {
            isRecording ? stop() : start()
        }
        .frame(minWidth: 120)
        .onDisappear { stop() }
    }

    private func start() {
        onRecordingChange(true)
        monitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { event in
            if event.keyCode == 53 { // Esc
                stop()
                return nil
            }
            let candidate = KeyCombo(
                keyCode: UInt32(event.keyCode),
                modifiers: KeyCombo.carbonModifiers(event.modifierFlags),
                key: KeyCombo.keyName(for: event))
            guard candidate.isSet else {
                NSSound.beep()
                return nil
            }
            combo = candidate
            stop()
            return nil
        }
    }

    private func stop() {
        if let monitor { NSEvent.removeMonitor(monitor) }
        let wasRecording = monitor != nil
        monitor = nil
        if wasRecording { onRecordingChange(false) }
    }
}

/// A tiny screen with the window's share filled in.
private struct SplitPreview: View {
    let fraction: CGFloat

    var body: some View {
        GeometryReader { geo in
            HStack(spacing: 1) {
                RoundedRectangle(cornerRadius: 2).fill(Color.accentColor)
                    .frame(width: geo.size.width * fraction)
                RoundedRectangle(cornerRadius: 2).fill(Color.secondary.opacity(0.3))
            }
        }
        .frame(width: 36, height: 20)
    }
}

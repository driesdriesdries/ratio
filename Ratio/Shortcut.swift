import Carbon.HIToolbox
import Foundation

/// What a shortcut does.
enum ShortcutAction: Codable, Hashable {
    /// Step through the ratio list on one side.
    case cycle(Side)
    /// Put the window on one side at one exact ratio.
    case place(Side, percent: Int)

    var label: String {
        switch self {
        case .cycle(let side): return "Cycle \(side.label.lowercased())"
        case .place(let side, let percent): return "\(side.label) \(percent)%"
        }
    }
}

struct Shortcut: Codable, Hashable, Identifiable {
    var id = UUID()
    var action: ShortcutAction
    var combo: KeyCombo

    private static let ctrlOpt = controlKey | optionKey
    private static let ctrlOptShift = controlKey | optionKey | shiftKey

    static let defaults: [Shortcut] = [
        Shortcut(action: .place(.left, percent: 40), combo: .arrow(kVK_LeftArrow, ctrlOpt)),
        Shortcut(action: .place(.right, percent: 60), combo: .arrow(kVK_RightArrow, ctrlOpt)),
        Shortcut(action: .cycle(.left), combo: .arrow(kVK_LeftArrow, ctrlOptShift)),
        Shortcut(action: .cycle(.right), combo: .arrow(kVK_RightArrow, ctrlOptShift)),
    ]
}

extension Side: Codable {}

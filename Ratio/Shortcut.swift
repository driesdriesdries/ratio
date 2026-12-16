import Carbon.HIToolbox
import Foundation

/// What a shortcut does.
enum ShortcutAction: Codable, Hashable {
    /// Step through the ratio list on one side.
    case cycle(Side)
    /// Put the window on one side at one exact ratio.
    case place(Side, percent: Int)
    /// Split the two front windows: the left one gets `leftPercent`, the right one the rest.
    case tile(leftPercent: Int)
    /// Fill the screen's usable area (menu bar and Dock stay visible).
    case fill

    var label: String {
        switch self {
        case .cycle(let side): return "Cycle \(side.label.lowercased())"
        case .place(let side, let percent): return "\(side.label) \(percent)%"
        case .tile(let left): return "Split \(left) / \(100 - left)"
        case .fill: return "Fill screen"
        }
    }
}

struct Shortcut: Codable, Hashable, Identifiable {
    var id = UUID()
    var action: ShortcutAction
    var combo: KeyCombo

    private static let ctrlOpt = controlKey | optionKey
    private static let ctrlOptShift = controlKey | optionKey | shiftKey

    static let tileDefault = Shortcut(action: .tile(leftPercent: 40), combo: .special(kVK_Space, ctrlOpt))
    static let fillDefault = Shortcut(action: .fill, combo: .special(kVK_Return, ctrlOpt))

    static let defaults: [Shortcut] = [
        Shortcut(action: .place(.left, percent: 40), combo: .special(kVK_LeftArrow, ctrlOpt)),
        Shortcut(action: .place(.right, percent: 60), combo: .special(kVK_RightArrow, ctrlOpt)),
        tileDefault,
        fillDefault,
        Shortcut(action: .cycle(.left), combo: .special(kVK_LeftArrow, ctrlOptShift)),
        Shortcut(action: .cycle(.right), combo: .special(kVK_RightArrow, ctrlOptShift)),
    ]
}

extension Side: Codable {}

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
    /// Move the window to the next (+1) or previous (-1) display, same place and size.
    case display(step: Int)

    var label: String {
        switch self {
        case .cycle(let side): return "Cycle \(side.label.lowercased())"
        case .place(let side, let percent): return "\(side.label) \(percent)%"
        case .tile(let left): return "Split \(left) / \(100 - left)"
        case .fill: return "Fill screen"
        case .display(let step): return step > 0 ? "Next display" : "Previous display"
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
    static let nextDisplayDefault = Shortcut(action: .display(step: 1), combo: .special(kVK_UpArrow, ctrlOptShift))
    static let previousDisplayDefault = Shortcut(action: .display(step: -1), combo: .special(kVK_DownArrow, ctrlOptShift))

    static let defaults: [Shortcut] = [
        Shortcut(action: .place(.left, percent: 40), combo: .special(kVK_LeftArrow, ctrlOpt)),
        Shortcut(action: .place(.right, percent: 60), combo: .special(kVK_RightArrow, ctrlOpt)),
        tileDefault,
        fillDefault,
        nextDisplayDefault,
        previousDisplayDefault,
        Shortcut(action: .cycle(.left), combo: .special(kVK_LeftArrow, ctrlOptShift)),
        Shortcut(action: .cycle(.right), combo: .special(kVK_RightArrow, ctrlOptShift)),
    ]
}

extension Side: Codable {}

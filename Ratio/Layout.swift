import CoreGraphics

enum Side: String, CaseIterable {
    case left, right

    var label: String { self == .left ? "Left" : "Right" }
}

/// A split ratio, stored as a whole percentage for the window's share of the screen.
struct Ratio: Hashable, Identifiable {
    var percent: Int
    var id: Int { percent }

    /// Thirds (33/34 and 66/67) snap exactly so two windows tile without a gap.
    var fraction: CGFloat {
        switch percent {
        case 33, 34: return 1.0 / 3.0
        case 66, 67: return 2.0 / 3.0
        default: return CGFloat(percent) / 100.0
        }
    }

    var label: String { "\(percent)%" }

    static let defaults: [Ratio] = [50, 60, 66, 33, 40].map { Ratio(percent: $0) }
    static let allowedRange = 10...90
}

enum Layout {
    /// The frame a window gets for `ratio` on `side` of `area`, in the same
    /// coordinate space as `area`. Rounded to whole points.
    static func frame(in area: CGRect, side: Side, ratio: Ratio) -> CGRect {
        let width = (area.width * ratio.fraction).rounded()
        let x = side == .left ? area.minX : area.maxX - width
        return CGRect(x: x, y: area.minY, width: width, height: area.height)
    }
}

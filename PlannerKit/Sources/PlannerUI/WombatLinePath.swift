import PlannerCore
import SwiftUI

/// A path of a `WombatLineFrame`, scaled from its square to the space it is given.
internal struct WombatLinePath: Shape {
    internal let path: String
    /// Mirrored about the middle of the question mark, to undo the mirroring of a wombat that looks left.
    internal let isTurned: Bool

    internal func path(in rect: CGRect) -> Path {
        var drawn = Path()
        for step in WombatLineFrame.steps(of: path) {
            guard let first = step.points.first, let end = step.points.last else {
                drawn.closeSubpath()
                continue
            }
            switch step.command {
            case "M":
                drawn.move(to: end)

            case "Q":
                drawn.addQuadCurve(to: end, control: first)

            case "C":
                drawn.addCurve(to: end, control1: first, control2: step.points[1])

            default:
                drawn.addLine(to: end)
            }
        }
        let middle = WombatLineFrame.markMiddle
        let turn = isTurned ? CGAffineTransform(translationX: middle + middle, y: 0).scaledBy(x: -1, y: 1) : .identity
        let scale = rect.width / WombatLineFrame.side
        let fit = CGAffineTransform(scaleX: scale, y: scale)
            .translatedBy(x: -WombatLineFrame.left, y: -WombatLineFrame.top)
        return drawn.applying(turn).applying(fit)
    }
}

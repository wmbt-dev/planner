import PlannerCore
import SwiftUI

/// A frame of the thinking wombat in the line style, `side` points each way, in the foreground style.
internal struct WombatLine: View {
    internal let frame: WombatLineFrame
    /// The columns the shimmer is on, counted as the cells of the pixel wombat, or `nil` without one.
    internal let band: ClosedRange<Double>?
    internal let side: Double
    /// Whether the wombat is mirrored to look left, so the question mark is turned back.
    internal let isMirrored: Bool

    /// Full where the wombat shows as it is and faint on the band.
    private var light: LinearGradient {
        let low = place(of: band?.lowerBound)
        let high = place(of: band?.upperBound)
        let faint = Color.black.opacity(WombatThinking.faint)
        return LinearGradient(
            stops: [
                Gradient.Stop(color: .black, location: low),
                Gradient.Stop(color: faint, location: low),
                Gradient.Stop(color: faint, location: high),
                Gradient.Stop(color: .black, location: high),
            ],
            startPoint: .leading,
            endPoint: .trailing
        )
    }

    // A mask of the whole drawing, so that the see-through colour does not add up where lines cross.
    internal var body: some View {
        Rectangle()
            .mask {
                ZStack {
                    WombatLinePath(path: frame.strokes, isTurned: false)
                        .stroke(style: line(WombatLineFrame.weight))
                    WombatLinePath(path: frame.thin, isTurned: isMirrored)
                        .stroke(style: line(WombatLineFrame.thinWeight))
                    WombatLinePath(path: frame.fills, isTurned: false)
                }
                .mask { light }
            }
    }

    private func line(_ weight: Double) -> StrokeStyle {
        StrokeStyle(lineWidth: weight / WombatLineFrame.side * side, lineCap: .round, lineJoin: .round)
    }

    /// Where the middle of `column` is across the drawing, from 0 to 1; the far edge without a band.
    private func place(of column: Double?) -> Double {
        let half = 0.5
        guard let column else {
            return 1
        }
        return min(max((column + half) / Double(WombatThought.side), 0), 1)
    }
}

import PlannerCore
import SwiftUI

/// The filled cells of a frame of the thinking wombat as one shape, so that no seams show between cells.
/// With a band it is either the cells in the columns of the band or the others.
internal struct WombatCells: Shape {
    /// A frame of `WombatThought`.
    internal let frame: String
    /// The columns the shimmer is on, or `nil` without one.
    internal let band: ClosedRange<Double>?
    internal let isUnderBand: Bool

    internal func path(in rect: CGRect) -> Path {
        let cell = rect.width / Double(WombatThought.side)
        var path = Path()
        for (row, line) in frame.split(separator: "\n").enumerated() {
            for (column, mark) in line.enumerated() where mark == "#" {
                if (band?.contains(Double(column)) ?? false) == isUnderBand {
                    path.addRect(CGRect(x: Double(column) * cell, y: Double(row) * cell, width: cell, height: cell))
                }
            }
        }
        return path
    }
}

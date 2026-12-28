import PlannerCore
import SwiftUI

/// Places blocks at their time and splits the width between overlapping ones, following `ColumnPlacement`.
internal struct TimelineColumnsLayout: Layout {
    /// The block a subview draws.
    internal struct Block: LayoutValueKey {
        internal static let defaultValue: TimelineBlock? = nil
    }

    private static let gap = 2.0

    /// Height of the whole day.
    internal let height: Double

    internal func sizeThatFits(proposal: ProposedViewSize, subviews _: Subviews, cache _: inout ()) -> CGSize {
        CGSize(width: proposal.replacingUnspecifiedDimensions().width, height: height)
    }

    internal func placeSubviews(
        in bounds: CGRect,
        proposal _: ProposedViewSize,
        subviews: Subviews,
        cache _: inout ()
    ) {
        for subview in subviews {
            guard let block = subview[Block.self] else {
                continue
            }
            let columnWidth = bounds.width / Double(max(block.placement.columnCount, 1))
            subview.place(
                at: CGPoint(
                    x: bounds.minX + columnWidth * Double(block.placement.column),
                    y: bounds.minY + block.top
                ),
                proposal: ProposedViewSize(
                    width: max(columnWidth - Self.gap, 0),
                    height: max(block.height - Self.gap, 0)
                )
            )
        }
    }
}

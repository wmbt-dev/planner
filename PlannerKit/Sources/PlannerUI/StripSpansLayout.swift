import PlannerCore
import SwiftUI

/// Places the chips of the strip above several days: each across the day columns of its span, in its row.
internal struct StripSpansLayout: Layout {
    /// The span a subview draws.
    internal struct Span: LayoutValueKey {
        internal static let defaultValue: StripSpan? = nil
    }

    /// How many days are on screen; they share the width equally, as the columns of the rail below do.
    internal let columnCount: Int
    /// Between rows.
    internal let spacing: Double
    /// Between the chips of neighbouring days.
    internal let columnGap: Double

    internal func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache _: inout ()) -> CGSize {
        let rows = (subviews.compactMap { $0[Span.self]?.row }.max() ?? -1) + 1
        return CGSize(
            width: proposal.replacingUnspecifiedDimensions().width,
            height: Double(rows) * rowHeight(of: subviews) + Double(max(rows - 1, 0)) * spacing
        )
    }

    internal func placeSubviews(
        in bounds: CGRect,
        proposal _: ProposedViewSize,
        subviews: Subviews,
        cache _: inout ()
    ) {
        let columnWidth = bounds.width / Double(max(columnCount, 1))
        let rowHeight = rowHeight(of: subviews)
        for subview in subviews {
            guard let span = subview[Span.self] else {
                continue
            }
            subview.place(
                at: CGPoint(
                    x: bounds.minX + columnWidth * Double(span.column),
                    y: bounds.minY + Double(span.row) * (rowHeight + spacing)
                ),
                proposal: ProposedViewSize(
                    width: max(columnWidth * Double(span.length) - columnGap, 0),
                    height: rowHeight
                )
            )
        }
    }

    private func rowHeight(of subviews: Subviews) -> Double {
        subviews.map { $0.sizeThatFits(.unspecified).height }.max() ?? 0
    }
}

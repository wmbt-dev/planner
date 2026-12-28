import SwiftUI

/// Lays views out in rows and starts a new row when the next one does not fit.
internal struct FlowLayout: Layout {
    internal let spacing: Double

    internal func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache _: inout ()) -> CGSize {
        let frames = frames(of: subviews, in: proposal.width ?? .infinity)
        return CGSize(
            width: proposal.width ?? frames.map(\.maxX).max() ?? 0,
            height: frames.map(\.maxY).max() ?? 0
        )
    }

    internal func placeSubviews(
        in bounds: CGRect,
        proposal _: ProposedViewSize,
        subviews: Subviews,
        cache _: inout ()
    ) {
        for (subview, frame) in zip(subviews, frames(of: subviews, in: bounds.width)) {
            subview.place(
                at: CGPoint(x: bounds.minX + frame.minX, y: bounds.minY + frame.minY),
                proposal: ProposedViewSize(frame.size)
            )
        }
    }

    private func frames(of subviews: Subviews, in width: Double) -> [CGRect] {
        var origin = CGPoint.zero
        var rowHeight = 0.0
        return subviews.map { subview in
            let ideal = subview.sizeThatFits(.unspecified)
            // A view wider than the row is squeezed into it, so its text truncates.
            let size = ideal.width > width
                ? subview.sizeThatFits(ProposedViewSize(width: width, height: nil))
                : ideal
            if origin.x > 0, origin.x + size.width > width {
                origin = CGPoint(x: 0, y: origin.y + rowHeight + spacing)
                rowHeight = 0
            }
            defer {
                origin.x += size.width + spacing
                rowHeight = max(rowHeight, size.height)
            }
            return CGRect(origin: origin, size: size)
        }
    }
}

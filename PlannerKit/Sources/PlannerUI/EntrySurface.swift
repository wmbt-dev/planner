import SwiftUI

/// Opaque background of a block or chip, filled with the calendar's colour; a reminder differs by its checkbox.
/// Hidden entries lose the fill, get a dashed outline and dim. An invitation not answered yet has a solid outline
/// and is see-through: the colour without the opaque ground under it. The selected entry is filled solid.
internal struct EntrySurface: ViewModifier {
    private static let cornerRadius = 8.0
    private static let fillOpacity = 0.2
    private static let invitationOpacity = 0.06
    private static let hiddenOpacity = 0.55
    private static let hiddenDash = 3.0
    private static let outlineWidth = 1.0

    internal let item: TimelineItem
    internal let isSelected: Bool

    @Environment(\.colorScheme)
    private var colorScheme

    internal func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: Self.cornerRadius)
        let isHidden = item.entry.isHidden
        let needsAnswer = item.entry.needsAnswer
        let fill = isSelected ? 1 : isHidden ? 0 : needsAnswer ? Self.invitationOpacity : Self.fillOpacity
        content
            // White text on the solid colour.
            .environment(\.colorScheme, isSelected ? .dark : colorScheme)
            .background(item.tint.opacity(fill))
            .background(needsAnswer && !isSelected ? AnyShapeStyle(.clear) : AnyShapeStyle(.background))
            .clipShape(shape)
            .overlay {
                if isHidden || needsAnswer, !isSelected {
                    shape.strokeBorder(
                        item.tint,
                        style: StrokeStyle(lineWidth: Self.outlineWidth, dash: isHidden ? [Self.hiddenDash] : [])
                    )
                }
            }
            .opacity(isHidden ? Self.hiddenOpacity : 1)
    }
}

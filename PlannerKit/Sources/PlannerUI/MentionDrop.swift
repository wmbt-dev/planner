import PlannerCore
import SwiftUI

/// Lets a reminder be dropped on an event to link the two: the event's notes then mention the reminder, see
/// `DayModel.mention`. The reminder comes as the link to it, see `ReminderLinkDrag`, so the drags that move an
/// entry, which carry its id as text, are not taken here. While a link is over the event, the event is outlined.
internal struct MentionDrop: ViewModifier {
    private static let radius = 8.0
    private static let fill = 0.15

    internal let entry: TimelineEntry
    internal let model: DayModel
    @State private var isTargeted = false

    internal func body(content: Content) -> some View {
        if entry.kind == .event {
            content
                .overlay {
                    if isTargeted {
                        RoundedRectangle(cornerRadius: Self.radius)
                            .fill(.tint.opacity(Self.fill))
                            .strokeBorder(.tint)
                            .allowsHitTesting(false)
                    }
                }
                .dropDestination(for: URL.self) { links, _ in
                    links.first.map { model.mention($0, inEvent: entry.id) } ?? false
                } isTargeted: { isOver in
                    isTargeted = isOver
                }
        } else {
            content
        }
    }
}

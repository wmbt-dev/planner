import PlannerCore
import SwiftUI

/// Lets a reminder of the Reminders view be dragged as the link to it, see `EntryLink`: onto an event of the
/// timeline, which then mentions it, or into another app.
internal struct ReminderLinkDrag: ViewModifier {
    internal let item: ReminderItem

    internal func body(content: Content) -> some View {
        if let link = EntryLink.reminder(item.externalID).url {
            content.draggable(link)
        } else {
            content
        }
    }
}

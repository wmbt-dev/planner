import PlannerCore
import SwiftUI

/// A reminder the notes of an entry mention, see `ReminderMention`: its title with its tick, and a click opens
/// it. One that Reminders no longer has is said to be gone; its line stays in the notes.
internal struct ReminderMentionRow: View {
    /// What the mention names the reminder by, see `ReminderItem.externalID`.
    internal let id: String
    internal let model: DayModel
    /// The reminder as Reminders has it; `nil` while it is read and when it is gone.
    @State private var item: ReminderItem?
    @State private var isRead = false

    internal var body: some View {
        Group {
            if let item {
                Button {
                    Task { await model.open(.reminder(id)) }
                } label: {
                    Label(item.title, systemImage: item.isCompleted ? "checkmark.circle.fill" : "circle")
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("\(item.title), \(item.isCompleted ? "completed" : "not completed")")
                .accessibilityHint("Opens the reminder")
            } else {
                Text(isRead ? "A linked reminder is no longer in Reminders." : "Linked reminder")
                    .foregroundStyle(.secondary)
            }
        }
        // Again after every reload, to show a tick or a title that changed.
        .task(id: model.reloads) {
            item = await model.reminder(linkedAs: id)
            isRead = true
        }
    }
}

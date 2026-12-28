import EventKit
import Foundation
import PlannerCore

extension EventKitStore {
    /// Every reminder of every list, with or without a due date; the completed ones only when asked for.
    public func allReminders(includingCompleted: Bool) async -> [ReminderItem] {
        let predicate = includingCompleted
            ? store.predicateForReminders(in: nil)
            : store.predicateForIncompleteReminders(withDueDateStarting: nil, ending: nil, calendars: nil)
        return await withCheckedContinuation { continuation in
            // @Sendable, because EventKit calls back on its own queue, not on the actor.
            store.fetchReminders(matching: predicate) { @Sendable reminders in
                continuation.resume(returning: (reminders ?? []).map { reminder in
                    ReminderItem(
                        id: reminder.calendarItemIdentifier,
                        title: reminder.title ?? "",
                        calendarID: reminder.calendar?.calendarIdentifier ?? "",
                        due: reminder.dueDateComponents,
                        priority: ReminderPriority(eventKitValue: reminder.priority),
                        isCompleted: reminder.isCompleted,
                        created: reminder.creationDate
                    )
                })
            }
        }
    }

    /// Ticks or unticks the reminder in Reminders. Throws when it is gone or its list refuses the save.
    public func setCompleted(_ isCompleted: Bool, reminderID: String) throws {
        guard let reminder = store.calendarItem(withIdentifier: reminderID) as? EKReminder else {
            throw gone()
        }
        reminder.isCompleted = isCompleted
        try store.save(reminder, commit: true)
    }

    private func gone() -> NSError {
        NSError(
            domain: "CalendarStore",
            code: 0,
            userInfo: [NSLocalizedDescriptionKey: "The reminder is no longer in Reminders."]
        )
    }
}

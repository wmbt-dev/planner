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
                continuation.resume(returning: (reminders ?? []).map(Self.item))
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

    /// Gives the reminder a new title in Reminders and touches nothing else of it. Throws when it is gone or its
    /// list refuses the save.
    public func setTitle(_ title: String, reminderID: String) throws {
        guard let reminder = store.calendarItem(withIdentifier: reminderID) as? EKReminder else {
            throw gone()
        }
        reminder.title = title
        do {
            try store.save(reminder, commit: true)
        } catch {
            // The store hands out the same object again; it must not keep what was not saved.
            reminder.reset()
            throw error
        }
    }

    /// Gives the reminder `tag` as its category, see `ReminderTags`, unless its notes hold tags already or it is
    /// gone: the check and the write are one step on the reminder as it is now, and touch nothing but the tag
    /// line. Throws when its list refuses the save.
    public func setCategory(_ tag: String, reminderID: String) throws {
        guard let reminder = store.calendarItem(withIdentifier: reminderID) as? EKReminder,
              ReminderTags.tags(in: reminder.notes ?? "").isEmpty else {
            return
        }
        reminder.notes = ReminderTags.setting([tag], in: reminder.notes ?? "")
        do {
            try store.save(reminder, commit: true)
        } catch {
            // The store hands out the same object again; it must not keep what was not saved.
            reminder.reset()
            throw error
        }
    }

    private func gone() -> NSError {
        NSError(
            domain: "CalendarStore",
            code: 0,
            userInfo: [NSLocalizedDescriptionKey: "The reminder is no longer in Reminders."]
        )
    }
}

import CoreGraphics
import EventKit
import Foundation
import PlannerCore

extension EventKitStore {
    /// The list the system puts new reminders in, if the user has one.
    public var defaultReminderListID: String? {
        store.defaultCalendarForNewReminders()?.calendarIdentifier
    }

    private static func color(hex: UInt32) -> CGColor {
        let channelMax = 255.0
        let mask: UInt32 = 0xFF
        let redShift: UInt32 = 16
        let greenShift: UInt32 = 8
        return CGColor(
            srgbRed: Double((hex >> redShift) & mask) / channelMax,
            green: Double((hex >> greenShift) & mask) / channelMax,
            blue: Double(hex & mask) / channelMax,
            alpha: 1
        )
    }

    /// Creates the reminder of `draft`, or with `entry` writes what the draft changes on that reminder.
    /// Throws EventKit's error when the list is gone or refuses the save. Whether it is completed is not touched.
    public func save(_ draft: ReminderDraft, over entry: TimelineEntry? = nil) throws {
        let reminder = try entry.map(existingReminder) ?? EKReminder(eventStore: store)
        let changes = DraftChanges(draft, since: entry == nil ? nil : self.draft(of: reminder))
        let gregorian = Calendar(identifier: .gregorian)
        let oldDue = reminder.dueDateComponents.flatMap(gregorian.date(from:))
        changes.apply(\.trimmedTitle) { reminder.title = $0 }
        // Without a list the save below fails with EventKit's own "no calendar" error.
        changes.apply(\.listID) { id in
            reminder.calendar = id.flatMap { store.calendar(withIdentifier: $0) }
        }
        changes.apply(\.dueDay) { _ in reminder.dueDateComponents = draft.due() }
        changes.apply(\.dueTime) { _ in reminder.dueDateComponents = draft.due() }
        changes.apply(\.repeats) { reminder.setRepeat($0, end: draft.repeatEnd) }
        changes.apply(\.repeatEnd) { reminder.setRepeat(draft.repeats, end: $0) }
        changes.apply(\.alerts) { reminder.setAlerts($0) }
        // Reminders shows a reminder by its alert at the due time, so that alert has to move with the due time.
        let newDue = draft.due().flatMap(gregorian.date(from:))
        let alerts = alertsFollowingDue(draft.alerts, from: oldDue, to: newDue, isTimed: draft.dueTime != nil)
        if alerts != draft.alerts {
            reminder.setAlerts(alerts)
        }
        changes.apply(\.priority) { reminder.priority = $0.rawValue }
        changes.apply(\.link) { _ in reminder.url = draft.url }
        changes.apply(\.notes) { reminder.notes = $0.isEmpty ? nil : $0 }
        do {
            try store.save(reminder, commit: true)
        } catch {
            if entry != nil {
                // The store hands out the same object again; it must not keep what was not saved.
                reminder.reset()
            }
            throw error
        }
    }

    /// Creates a reminder list in the account of the list the system puts new reminders in, and returns its id.
    /// Throws when there is no such account, or EventKit's error when the account refuses the list.
    public func createReminderList(named name: String, colorHex: UInt32) throws -> String {
        guard let source = store.defaultCalendarForNewReminders()?.source else {
            throw NSError(
                domain: "CalendarStore",
                code: 0,
                userInfo: [NSLocalizedDescriptionKey: "There is no Reminders account to put a new list in."]
            )
        }
        let list = EKCalendar(for: .reminder, eventStore: store)
        list.title = name
        list.source = source
        list.cgColor = Self.color(hex: colorHex)
        try store.saveCalendar(list, commit: true)
        return list.calendarIdentifier
    }

    /// Renames and recolours the reminder list `listID`. Throws when it is gone, or EventKit's error when the
    /// account refuses the change.
    public func updateReminderList(_ listID: String, name: String, colorHex: UInt32) throws {
        let list = try reminderList(listID)
        list.title = name
        list.cgColor = Self.color(hex: colorHex)
        try store.saveCalendar(list, commit: true)
    }

    /// Deletes the reminder list `listID` with every reminder in it, which cannot be undone. Throws when it is
    /// gone, or EventKit's error when the account refuses.
    public func deleteReminderList(_ listID: String) throws {
        try store.removeCalendar(try reminderList(listID), commit: true)
    }

    /// The fields of `reminder` as the editor shows them.
    internal func draft(of reminder: EKReminder) -> ReminderDraft {
        var draft = ReminderDraft(due: reminder.dueDateComponents)
        draft.title = reminder.title ?? ""
        draft.listID = reminder.calendar?.calendarIdentifier
        (draft.repeats, draft.repeatEnd) = reminder.entryRepeat
        draft.alerts = reminder.entryAlerts
        draft.priority = ReminderDraft.Priority(level: reminder.priority)
        draft.link = reminder.url?.absoluteString ?? ""
        draft.notes = reminder.notes ?? ""
        return draft
    }

    private func reminderList(_ listID: String) throws -> EKCalendar {
        guard let list = store.calendar(withIdentifier: listID), list.allowedEntityTypes.contains(.reminder) else {
            throw NSError(
                domain: "CalendarStore",
                code: 0,
                userInfo: [NSLocalizedDescriptionKey: "The list is no longer in Reminders."]
            )
        }
        return list
    }
}

import EventKit
import Foundation
import PlannerCore

/// How far from its planned start a moved occurrence of a series is looked for: a week.
private let occurrenceMargin = 604_800.0

/// What the links to an entry need, see `EntryLink`: they name it by the identifier of its account.
extension EventKitStore {
    internal static func item(of reminder: EKReminder) -> ReminderItem {
        ReminderItem(
            id: reminder.calendarItemIdentifier,
            title: reminder.title ?? "",
            calendarID: reminder.calendar?.calendarIdentifier ?? "",
            due: reminder.dueDateComponents,
            priority: ReminderPriority(eventKitValue: reminder.priority),
            isCompleted: reminder.isCompleted,
            created: reminder.creationDate,
            externalID: reminder.calendarItemExternalIdentifier,
            tags: ReminderTags.tags(in: reminder.notes ?? "")
        )
    }

    /// The reminder with the identifier this device has for it, open or completed; `nil` when it is gone.
    public func reminder(withID id: String) -> ReminderItem? {
        (store.calendarItem(withIdentifier: id) as? EKReminder).map(Self.item)
    }

    /// The reminder a link names by `ReminderItem.externalID`, open or completed; `nil` when Reminders has none.
    public func reminder(linkedAs externalID: String) -> ReminderItem? {
        let found = store.calendarItems(withExternalIdentifier: externalID).lazy.compactMap { $0 as? EKReminder }
        return found.first.map(Self.item)
    }

    /// When the event a link names by `EventSnapshot.stableID` starts now; `nil` when the calendar has none.
    public func start(ofEventLinkedAs stableID: String) -> Date? {
        let whole = store.calendarItems(withExternalIdentifier: stableID).lazy.compactMap { $0 as? EKEvent }
        // An event that is not of a series is one item, wherever it was moved to.
        if let event = whole.first(where: { !$0.hasRecurrenceRules && !$0.isDetached }) {
            return event.startDate
        }
        guard let series = EntryLink.occurrence(ofStableID: stableID) else {
            return nil
        }
        // Around its planned start, then around now: a widget links to what is on today, wherever it was moved from.
        // shortcut: misses an occurrence moved more than a week from its planned start to more than a week from
        // now, put its start in the link if that comes up.
        let found = [series.moment, Date.now].lazy.compactMap { middle in
            let near = self.store.predicateForEvents(
                withStart: middle.addingTimeInterval(-occurrenceMargin),
                end: middle.addingTimeInterval(occurrenceMargin),
                calendars: nil
            )
            return self.store.events(matching: near).first { event in
                event.calendarItemExternalIdentifier == series.externalID && event.occurrenceDate == series.moment
            }
        }
        return found.first?.startDate
    }
}

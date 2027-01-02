import Foundation

/// One reminder list in the Reminders view, with the reminders it shows.
public struct ReminderSection: Sendable, Hashable, Identifiable {
    /// One reminder of the list.
    public struct Row: Sendable, Hashable, Identifiable {
        public let item: ReminderItem
        /// When it is due where the user is, or `nil` for no due date.
        public let due: Date?
        /// Open and due before today, by the rule of the timeline; as before the tick for one that `isTicked`.
        public let isOverdue: Bool
        /// Ticked a moment ago and still in its place among the open ones, see `JustCompleted`: `item` reads as
        /// open, so that it is ordered and grouped as before the tick.
        public var isTicked = false

        public var id: String {
            item.id
        }

        /// The reminder as the details pane takes it.
        public var entry: TimelineEntry {
            TimelineEntry(
                id: item.id,
                title: item.title,
                kind: .reminder,
                interval: item.due?.hour == nil ? nil : due.map { DateInterval(start: $0, duration: reminderDuration) },
                calendarIDs: [item.calendarID],
                isCompleted: item.isCompleted || isTicked,
                isOverdue: isOverdue
            )
        }
    }

    public let list: CalendarInfo
    public let rows: [Row]
    /// How many reminders of the list are not completed, shown or not.
    public let openCount: Int

    public var id: String {
        list.id
    }
}

/// The sections of the Reminders view: one for each of `lists`, in their order. One with no reminder to show is
/// kept, so that a new list is there at once and a reminder can be added to it.
///
/// In a section the open reminders come first: those with a due date in date order, then those without, by title.
/// Completed ones follow in the same order when `showsCompleted` is on. When it is off, one of `ticked`, the
/// reminders by id with the moment each was ticked, stays in its place for a moment after `today`, which is
/// now: see `JustCompleted`.
/// A reminder of a list that is not in `lists` is left out; that is how the calendar set filters.
public func reminderSections(
    _ reminders: [ReminderItem],
    lists: [CalendarInfo],
    showsCompleted: Bool,
    today: Date,
    calendar: Calendar,
    ticked: [String: Date] = [:]
) -> [ReminderSection] {
    let startOfToday = calendar.startOfDay(for: today)
    let byList = Dictionary(grouping: reminders, by: \.calendarID)
    return lists.map { list in
        let all = byList[list.id] ?? []
        let rows = all
            .compactMap { item -> ReminderSection.Row? in
                let due = item.due.flatMap { dueDate(of: $0, calendar: calendar) }
                guard !showsCompleted, item.isCompleted else {
                    let isOverdue = !item.isCompleted && due.map { $0 < startOfToday } ?? false
                    return ReminderSection.Row(item: item, due: due, isOverdue: isOverdue)
                }
                guard JustCompleted.shows(tickedAt: ticked[item.id], at: today) else {
                    return nil
                }
                var open = item
                open.isCompleted = false
                // Overdue as before the tick, or it would change its group for its moment.
                let wasOverdue = due.map { $0 < startOfToday } ?? false
                return ReminderSection.Row(item: open, due: due, isOverdue: wasOverdue, isTicked: true)
            }
            .sorted(by: precedes)
        return ReminderSection(list: list, rows: rows, openCount: all.count { !$0.isCompleted })
    }
}

internal func precedes(_ first: ReminderSection.Row, _ second: ReminderSection.Row) -> Bool {
    if first.item.isCompleted != second.item.isCompleted {
        return second.item.isCompleted
    }
    if first.due != second.due {
        // No due date sorts last.
        return first.due ?? .distantFuture < second.due ?? .distantFuture
    }
    let order = first.item.title.localizedStandardCompare(second.item.title)
    return order == .orderedSame ? first.id < second.id : order == .orderedAscending
}

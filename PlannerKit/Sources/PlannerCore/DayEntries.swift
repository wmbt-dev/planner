import Foundation

/// Length a timed reminder takes on the rail, in seconds; a reminder has a due time but no duration,
/// and a short block leaves room for the day.
internal let reminderDuration: TimeInterval = 1_200

/// The entries of `day`: events in start order, then reminders in due order.
///
/// An event shows on every day it overlaps; on a day it covers from midnight to midnight it is untimed, like an
/// all-day event, whatever its own flag says (Google's out-of-office events are timed, 12 to 12).
/// Copies of one event in several calendars fold into one entry.
/// A reminder shows on its due day, except that an open one due before `today`
/// shows on `today` instead, untimed and marked overdue. A completed one stays on its due day, ticked.
public func dayEntries(
    events: [EventSnapshot],
    reminders: [ReminderSnapshot],
    on day: DateInterval,
    today: Date,
    calendar: Calendar
) -> [TimelineEntry] {
    let dueReminders = reminders.compactMap { reminder in
        dueDate(of: reminder.due, calendar: calendar).map { (reminder: reminder, due: $0) }
    }
    .sorted { ($0.due, $0.reminder.title) < ($1.due, $1.reminder.title) }
    let startOfToday = calendar.startOfDay(for: today)
    return eventEntries(events, on: day, calendar: calendar) + dueReminders.compactMap { item in
        entry(for: item.reminder, due: item.due, on: day, today: startOfToday, calendar: calendar)
    }
}

/// Whether something lasting `interval` shows on `day`. Ending exactly at midnight does not count as the next day.
internal func isShown(_ interval: DateInterval, on day: DateInterval) -> Bool {
    interval.start < day.end && (interval.end > day.start || interval.start >= day.start)
}

/// Events of `day` in start order, with duplicates folded into the first copy.
private func eventEntries(_ events: [EventSnapshot], on day: DateInterval, calendar: Calendar) -> [TimelineEntry] {
    var entries: [TimelineEntry] = []
    var indexByKey: [DuplicateKey: Int] = [:]
    for event in sortedByStart(events) {
        guard let entry = entry(for: event, on: day, calendar: calendar) else {
            continue
        }
        let key = DuplicateKey(event, calendar: calendar)
        if let index = indexByKey[key] {
            absorb(entry, into: &entries[index])
        } else {
            indexByKey[key] = entries.count
            entries.append(entry)
        }
    }
    return entries
}

/// Adds a duplicate's calendars to `entry`, and its location and call link where `entry` has none.
private func absorb(_ copy: TimelineEntry, into entry: inout TimelineEntry) {
    for calendarID in copy.calendarIDs where !entry.calendarIDs.contains(calendarID) {
        entry.copyIDs[calendarID] = copy.id
        entry.calendarIDs.append(calendarID)
    }
    entry.hideKeys += copy.hideKeys
    entry.location = entry.location ?? copy.location
    entry.needsAnswer = entry.needsAnswer || copy.needsAnswer
    entry.isRepeating = entry.isRepeating || copy.isRepeating
    if copy.linkedReminders.count > entry.linkedReminders.count {
        entry.linkedReminders = copy.linkedReminders
    }
    entry.answerCalendarID = entry.answerCalendarID ?? copy.answerCalendarID
    if entry.callURL == nil {
        entry.joinService = copy.joinService
        entry.callURL = copy.callURL
    }
}

private func entry(for event: EventSnapshot, on day: DateInterval, calendar: Calendar) -> TimelineEntry? {
    let interval = DateInterval(start: event.start, end: max(event.start, event.end))
    guard isShown(interval, on: day) else {
        return nil
    }
    let coversDay = event.isAllDay || (interval.start <= day.start && interval.end >= day.end)
    var made = TimelineEntry(
        id: event.id,
        title: event.title,
        interval: coversDay ? nil : interval,
        calendarIDs: [event.calendarID],
        location: event.location,
        joinService: event.callLink?.service,
        callURL: event.callLink?.url,
        isAllDay: coversDay,
        hideKeys: [HideKey(event, calendar: calendar)],
        needsAnswer: event.needsAnswer
    )
    made.answerCalendarID = event.needsAnswer ? event.calendarID : nil
    made.stableID = event.stableID
    made.isRepeating = event.isRepeating
    made.linkedReminders = ReminderMention.ids(in: event.notes ?? "")
    return made
}

private func entry(
    for reminder: ReminderSnapshot,
    due: Date,
    on day: DateInterval,
    today: Date,
    calendar: Calendar
) -> TimelineEntry? {
    let isOverdue = !reminder.isCompleted && due < today
    guard calendar.startOfDay(for: isOverdue ? today : due) == day.start else {
        return nil
    }
    return TimelineEntry(
        // A repeating reminder keeps its identifier, so the due date tells its occurrences apart.
        id: "\(reminder.id)@\(due.timeIntervalSince1970)",
        title: reminder.title,
        kind: .reminder,
        interval: reminder.due.hour == nil || isOverdue ? nil : DateInterval(start: due, duration: reminderDuration),
        calendarIDs: [reminder.calendarID],
        isCompleted: reminder.isCompleted,
        isOverdue: isOverdue
    )
}

/// The moment `due` falls on for the user of `calendar`.
internal func dueDate(of due: DateComponents, calendar: Calendar) -> Date? {
    var gregorian = Calendar(identifier: .gregorian)
    gregorian.timeZone = calendar.timeZone
    var due = due
    if due.hour == nil {
        // Due on a day: that day wherever the user is.
        due.timeZone = nil
    }
    return gregorian.date(from: due)
}

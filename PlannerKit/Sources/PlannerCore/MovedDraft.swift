import Foundation

/// `draft` as an all-day entry on `day`, as after a drag to the all-day row: an event keeps the days it covers,
/// one if it had a time; a reminder is due that day at no time.
public func allDayDraft(_ draft: EntryDraft, on day: Date, calendar: Calendar) -> EntryDraft {
    switch draft {
    case .event(var event):
        if !event.isAllDay {
            event.isAllDay = true
            event.end = event.start
        }
        // The end moves with the start.
        event.start = calendar.startOfDay(for: day)
        return .event(event)

    case .reminder(var reminder):
        reminder.dueDay = day
        reminder.dueTime = nil
        return .reminder(reminder)
    }
}

/// `draft` at another time, as after a drag on the timeline: an event takes the interval and is no longer
/// all-day, a reminder is due at its start.
public func movedDraft(_ draft: EntryDraft, to interval: DateInterval) -> EntryDraft {
    switch draft {
    case .event(var event):
        event.isAllDay = false
        event.start = interval.start
        event.end = interval.end
        return .event(event)

    case .reminder(var reminder):
        reminder.dueDay = interval.start
        reminder.dueTime = interval.start
        return .reminder(reminder)
    }
}

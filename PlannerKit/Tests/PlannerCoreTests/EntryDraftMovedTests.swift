import Foundation
import PlannerCore
import Testing

private let hour = 3_600.0
private let startSeconds = 1_798_070_400.0
private let start = Date(timeIntervalSince1970: startSeconds)

@Test
internal func anEntryDroppedOnTheAllDayRowIsAllDayOnThatDayAndKeepsItsDays() throws {
    var gregorian = Calendar(identifier: .gregorian)
    gregorian.timeZone = try #require(TimeZone(identifier: "UTC"))
    let day = 24 * hour
    let timed = EventDraft(start: start + 9 * hour, end: start + 10 * hour)
    var twoDays = EventDraft(start: start, end: start + 2 * day - 1)
    twoDays.isAllDay = true
    var reminder = ReminderDraft(dueDay: start)
    reminder.dueTime = start + 9 * hour
    let target = start + 3 * day + 5 * hour

    guard
        case .event(let fromTimed) = allDayDraft(.event(timed), on: target, calendar: gregorian),
        case .event(let moved) = allDayDraft(.event(twoDays), on: target, calendar: gregorian),
        case .reminder(let due) = allDayDraft(.reminder(reminder), on: target, calendar: gregorian)
    else {
        Issue.record("The kind changed")
        return
    }
    #expect(fromTimed.isAllDay)
    #expect(fromTimed.start == start + 3 * day)
    #expect(fromTimed.end == fromTimed.start)
    #expect(moved.start == start + 3 * day)
    #expect(moved.end == start + 5 * day - 1)
    #expect(due.dueDay == target)
    #expect(due.dueTime == nil)
    // Dropped where it is: nothing to save.
    #expect(allDayDraft(.event(twoDays), on: start + hour, calendar: gregorian) == .event(twoDays))
}

@Test
internal func aMovedEventTakesTheIntervalAndAMovedReminderIsDueAtItsStart() {
    var event = EventDraft(start: start, end: start + hour)
    event.isAllDay = true
    let target = DateInterval(start: start + 5 * hour, duration: hour / 2)

    let movedEvent = movedDraft(.event(event), to: target)
    let movedReminder = movedDraft(.reminder(ReminderDraft(dueDay: nil)), to: target)

    guard case .event(let newEvent) = movedEvent, case .reminder(let newReminder) = movedReminder else {
        Issue.record("The kind changed")
        return
    }
    #expect(newEvent.start == target.start)
    #expect(newEvent.end == target.end)
    #expect(!newEvent.isAllDay)
    #expect(newReminder.dueDay == target.start)
    #expect(newReminder.dueTime == target.start)
}

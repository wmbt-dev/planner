import Foundation
import PlannerCore
import Testing

private let hour = 3_600.0
private let utc: Calendar = {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = .gmt
    return calendar
}()
private let morning = 9.0
/// Ten days after "now", in seconds.
private let tenDays = 864_000.0
/// Midnight of the day on screen.
private let midnight = Date(timeIntervalSince1970: tenDays)

/// A draft made at `nowHour` o'clock (in the morning by default) for the day on screen, given by a time within it.
private func draft(nowHour: Double = morning) -> EventDraft {
    EventDraft(day: midnight + morning * hour, now: Date(timeIntervalSince1970: nowHour * hour), calendar: utc)
}

/// Hours of the day: the time now, and when the draft starts. At 23:30 the next hour would be tomorrow.
@Test(arguments: [(9.3, 10.0), (10.0, 11.0), (0.0, 1.0), (22.9, 23.0), (23.5, 23.0)])
internal func draftStartsOnTheDayOnScreenAtTheNextWholeHour(nowHour: Double, expected: Double) {
    let new = draft(nowHour: nowHour)

    #expect(new.start == midnight + expected * hour)
    #expect(new.end == new.start + hour)
    #expect(!new.isAllDay)
}

/// Hours the start and then the end are moved by, and how long the event is afterwards.
@Test(arguments: [
    (2.0, 0.0, 1.0), (-3.0, 0.0, 1.0), (0.0, 2.0, 3.0), (0.0, -1.0, 0.0), (0.0, -5.0, 0.0), (4.0, -9.0, 0.0),
])
internal func endIsNeverBeforeTheStart(startShift: Double, endShift: Double, expectedHours: Double) {
    var new = draft()
    let start = new.start + startShift * hour

    new.start = start
    new.end += endShift * hour

    #expect(new.start == start)
    #expect(new.end == start + expectedHours * hour)
}

@Test(arguments: [
    ("Lunch", "work", true), ("  Lunch \n", "work", true), ("", "work", false), (" \n", "work", false),
    ("Lunch", nil, false),
])
internal func draftNeedsATitleAndACalendar(title: String, calendarID: String?, expected: Bool) {
    var new = draft()
    new.title = title
    new.calendarID = calendarID

    #expect(new.isValid == expected)
    #expect(new.trimmedTitle == title.trimmingCharacters(in: .whitespacesAndNewlines))
}

/// Work is read-only and Inbox is a reminder list, so neither can take a new event.
@Test(arguments: [("home", "home"), ("family", "family"), ("work", "home"), ("inbox", "home"), (nil, "home")])
internal func newEventGoesToTheDefaultCalendarWhenItAcceptsChanges(preferred: String?, expected: String) {
    let calendars = newEventCalendars([
        CalendarInfo(id: "work", name: "Work", colorHex: 0, allowsModifications: false),
        CalendarInfo(id: "home", name: "Home", colorHex: 0),
        CalendarInfo(id: "inbox", name: "Inbox", colorHex: 0, isReminderList: true),
        CalendarInfo(id: "family", name: "Family", colorHex: 0),
    ])

    #expect(calendars.map(\.id) == ["home", "family"])
    #expect(newEventCalendarID(preferred: preferred, in: calendars) == expected)
    #expect(newEventCalendarID(preferred: preferred, in: []) == nil)
}

/// A click on the grid gives the start only, a drag the end too.
@Test(arguments: [(nil, 1.0), (0.25, 0.25), (3.0, 3.0)] as [(Double?, Double)])
internal func draftFromTheGridIsAnHourLongUnlessTheEndIsGiven(endAfterHours: Double?, expectedHours: Double) {
    let start = midnight + morning * hour

    let new = EventDraft(start: start, end: endAfterHours.map { start + $0 * hour }, calendar: utc)

    #expect(new.start == start)
    #expect(new.end == start + expectedHours * hour)
    #expect(new.timeZoneID == utc.timeZone.identifier)
}

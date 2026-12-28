import Foundation
import PlannerCore
import Testing

private let hour = 3_600.0
private let dayLength = 86_400.0
/// Thursday 24 December 2026, 00:00 UTC; every time below counts hours from it.
private let midnightSeconds = 1_798_070_400.0
private let midnight = Date(timeIntervalSince1970: midnightSeconds)
private let day = DateInterval(start: midnight, duration: dayLength)

private func utcCalendar() throws -> Calendar {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = try #require(TimeZone(identifier: "UTC"))
    return calendar
}

@Test(arguments: [
    (9.0, 10.0, true),
    // Runs over midnight, on either side.
    (-1.0, 1.0, true),
    (23.0, 25.0, true),
    // Only touches the day.
    (-1.0, 0.0, false),
    (24.0, 25.0, false),
    // Zero length.
    (0.0, 0.0, true),
    (24.0, 24.0, false),
])
internal func eventShowsOnTheDaysItOverlaps(start: Double, end: Double, isShown: Bool) throws {
    let event = EventSnapshot(id: "event", title: "", start: midnight + start * hour, end: midnight + end * hour)

    let entries = dayEntries(events: [event], reminders: [], on: day, today: midnight, calendar: try utcCalendar())

    #expect(entries.map(\.interval) == (isShown ? [DateInterval(start: event.start, end: event.end)] : []))
}

@Test(arguments: [
    // Midnight to midnight, and longer on either side.
    (0.0, 24.0, true),
    (-48.0, 48.0, true),
    (-1.0, 24.0, true),
    // Leaves part of the day free.
    (0.0, 23.0, false),
    (1.0, 48.0, false),
])
internal func timedEventCoveringTheWholeDayIsUntimed(start: Double, end: Double, isUntimed: Bool) throws {
    let event = EventSnapshot(id: "event", title: "", start: midnight + start * hour, end: midnight + end * hour)

    let entries = dayEntries(events: [event], reminders: [], on: day, today: midnight, calendar: try utcCalendar())

    #expect(entries.map(\.isAllDay) == [isUntimed])
    #expect(entries.map { $0.interval == nil } == [isUntimed])
}

@Test
internal func eventKeepsItsDetails() throws {
    let link = try #require(CallLink(in: ["https://zoom.us/j/1"]))
    let event = EventSnapshot(
        id: "event",
        title: "Offsite",
        start: midnight,
        end: midnight + 24 * hour,
        isAllDay: true,
        calendarID: "work",
        location: "Room 4",
        callLink: link
    )

    let entries = dayEntries(events: [event], reminders: [], on: day, today: midnight, calendar: try utcCalendar())

    let expected = TimelineEntry(
        id: "event",
        title: "Offsite",
        calendarIDs: ["work"],
        location: "Room 4",
        joinService: "Zoom",
        callURL: link.url,
        isAllDay: true,
        hideKeys: [HideKey(event, calendar: try utcCalendar())]
    )
    #expect(entries == [expected])
}

/// Due "day hour" in December 2026, seen at noon on the 24th. Expected: "day", then its time or "strip" or "overdue".
@Test(arguments: [
    ("24", "24 strip"),
    ("24 14", "24 14.0"),
    // Earlier today is not overdue: it stays at its time.
    ("24 9", "24 9.0"),
    ("23", "24 overdue"),
    ("23 14", "24 overdue"),
    ("1", "24 overdue"),
    ("25", "25 strip"),
    ("25 0", "25 0.0"),
])
internal func reminderShowsOnceOnItsDayOrToday(dueText: String, expected: String) throws {
    let numbers = dueText.split(separator: " ").compactMap { Int($0) }
    let due = DateComponents(year: 2_026, month: 12, day: numbers[0], hour: numbers.dropFirst().first)
    let reminder = ReminderSnapshot(id: "reminder", title: "Parcel", due: due, calendarID: "inbox")
    let calendar = try utcCalendar()

    let shown = (22...26).flatMap { number in
        let start = midnight + Double(number - 24) * 24 * hour
        return dayEntries(
            events: [],
            reminders: [reminder],
            on: DateInterval(start: start, duration: 24 * hour),
            today: midnight + 12 * hour,
            calendar: calendar
        )
        .map { entry in
            let time = entry.interval.map { String($0.start.timeIntervalSince(start) / hour) }
            return "\(number) \(entry.isOverdue ? "overdue" : time ?? "strip")"
        }
    }

    #expect(shown == [expected])
}

@Test
internal func completedReminderStaysTickedOnItsDueDay() throws {
    let due = DateComponents(year: 2_026, month: 12, day: 23, hour: 9)
    let reminder = ReminderSnapshot(id: "done", title: "Parcel", due: due, calendarID: "inbox", isCompleted: true)
    let calendar = try utcCalendar()
    let yesterday = DateInterval(start: midnight - 24 * hour, duration: 24 * hour)
    let today = midnight + 12 * hour

    let onDueDay = dayEntries(events: [], reminders: [reminder], on: yesterday, today: today, calendar: calendar)
    let onToday = dayEntries(events: [], reminders: [reminder], on: day, today: today, calendar: calendar)

    #expect(onDueDay.map(\.isCompleted) == [true])
    #expect(onDueDay.map(\.isOverdue) == [false])
    #expect(onDueDay.first?.interval != nil)
    #expect(onToday.isEmpty)
}

/// A due time carries its time zone; a due day is the same day everywhere.
@Test(arguments: [(20, 4.0), (nil, nil)] as [(Int?, Double?)])
internal func reminderTimeZoneMattersOnlyForATime(dueHour: Int?, expectedHour: Double?) throws {
    let losAngeles = try #require(TimeZone(identifier: "America/Los_Angeles"))
    let dueDay = dueHour == nil ? 24 : 23
    let due = DateComponents(timeZone: losAngeles, year: 2_026, month: 12, day: dueDay, hour: dueHour)
    let reminder = ReminderSnapshot(id: "reminder", title: "", due: due, calendarID: "")

    let entries = dayEntries(events: [], reminders: [reminder], on: day, today: midnight, calendar: try utcCalendar())

    #expect(entries.map(\.interval?.start) == [expectedHour.map { midnight + $0 * hour }])
}

@Test
internal func ordersEventsThenRemindersByDue() throws {
    let events = [10.0, 9.0].map { start in
        EventSnapshot(id: "\(start)", title: "\(start)", start: midnight + start * hour, end: midnight + 11 * hour)
    }
    let reminders = [24, 22, 23].map { (dueDay: Int) in
        ReminderSnapshot(
            id: "\(dueDay)",
            title: "\(dueDay)",
            due: DateComponents(year: 2_026, month: 12, day: dueDay),
            calendarID: ""
        )
    }

    let calendar = try utcCalendar()
    let entries = dayEntries(events: events, reminders: reminders, on: day, today: midnight, calendar: calendar)

    #expect(entries.map(\.title) == ["9.0", "10.0", "22", "23", "24"])
}

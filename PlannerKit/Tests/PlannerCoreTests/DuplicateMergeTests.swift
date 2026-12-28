import Foundation
import PlannerCore
import Testing

private let hour = 3_600.0
private let dayLength = 86_400.0
/// Thursday 24 December 2026, 00:00 UTC.
private let midnightSeconds = 1_798_070_400.0
private let midnight = Date(timeIntervalSince1970: midnightSeconds)
private let day = DateInterval(start: midnight, duration: dayLength)

private func entries(_ events: [EventSnapshot]) throws -> [TimelineEntry] {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = try #require(TimeZone(identifier: "UTC"))
    return dayEntries(events: events, reminders: [], on: day, today: midnight, calendar: calendar)
}

private func event(
    _ id: String,
    _ title: String,
    in calendarID: String,
    from start: Double,
    to end: Double,
    isAllDay: Bool = false,
    location: String? = nil
) -> EventSnapshot {
    EventSnapshot(
        id: id,
        title: title,
        start: midnight + start * hour,
        end: midnight + end * hour,
        isAllDay: isAllDay,
        calendarID: calendarID,
        location: location
    )
}

@Test
internal func allDayCopiesMergeEvenWhenTheirEndsDifferBySeconds() throws {
    let lastSecond = 24 - 1 / hour
    let merged = try entries([
        event("a", "Christmas Eve", in: "holidays", from: 0, to: lastSecond, isAllDay: true),
        event("b", "Christmas Eve", in: "family", from: 0, to: lastSecond - 1 / hour, isAllDay: true),
    ])

    #expect(merged.map { Set($0.calendarIDs) } == [["holidays", "family"]])
}

@Test
internal func mergedEntryGivesTheCopyOfEachCalendar() throws {
    let merged = try #require(try entries([
        event("a", "Sync", in: "work", from: 9, to: 10),
        event("b", "Sync", in: "personal", from: 9, to: 10),
    ]).first)
    let copy = merged.copy(in: "personal")

    #expect(merged.copy(in: "work") == merged)
    #expect(copy.id != merged.id)
    #expect(copy.id.hasPrefix("b"))
    #expect(copy.calendarIDs == ["personal"])
    #expect(merged.copy(in: "elsewhere") == merged)
}

@Test
internal func timedCopiesMergeAcrossCaseSpacesAndAccents() throws {
    let merged = try entries([
        event("a", "Café sync", in: "work", from: 9, to: 10),
        event("b", " cafe SYNC ", in: "personal", from: 9, to: 10, location: "Room 4"),
    ])

    #expect(merged.map { Set($0.calendarIDs) } == [["work", "personal"]])
    #expect(merged.first?.location == "Room 4")
}

@Test(arguments: [
    // Different time.
    (9.0, 10.0, "Sync", false),
    (9.5, 10.5, "Sync", false),
    // Different title.
    (9.0, 10.0, "Review", false),
    // Timed and all-day never merge.
    (9.0, 10.0, "Sync", true),
])
internal func differentEventsStayApart(start: Double, end: Double, title: String, isAllDay: Bool) throws {
    let merged = try entries([
        event("a", "Sync", in: "work", from: 9, to: 10.5),
        event("b", title, in: "personal", from: start, to: end, isAllDay: isAllDay),
    ])

    #expect(merged.count == 2)
}

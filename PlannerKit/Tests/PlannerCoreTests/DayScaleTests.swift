import Foundation
import PlannerCore
import Testing

private let midnight = Date(timeIntervalSince1970: 0)
private let pointsPerHour = 60.0
private let scale = DayScale(dayStart: midnight, hourHeight: pointsPerHour)

@Test(arguments: [(0.0, 0.0), (90.0, 90.0), (1_440.0, 1_440.0), (-30.0, -30.0)])
internal func offsetFollowsTheClock(minutes: Double, expected: Double) {
    #expect(scale.offset(for: midnight + minutes * 60) == expected)
}

@Test(arguments: [(0.0, 0.0), (1_800.0, 30.0), (5_400.0, 90.0)])
internal func heightFollowsDuration(duration: TimeInterval, expected: Double) {
    #expect(scale.height(for: duration) == expected)
}

@Test(arguments: [
    (67.0, 15, 60.0),
    (68.0, 15, 75.0),
    (67.4, 1, 67.0),
    (67.4, 0, 67.0),
    (89.0, 60, 60.0),
    (-8.0, 15, -15.0),
])
internal func offsetSnapsToTheNearestStep(offset: Double, snapMinutes: Int, expectedMinutes: Double) {
    #expect(scale.date(atOffset: offset, snapMinutes: snapMinutes) == midnight + expectedMinutes * 60)
}

/// Offsets in points, one per minute; the expected start and end in minutes after midnight, in 15-minute steps.
@Test(arguments: [
    (67.0, 67.0, 60.0, 75.0),
    (74.9, 74.9, 60.0, 75.0),
    (75.0, 75.0, 75.0, 90.0),
    (60.0, 130.0, 60.0, 135.0),
    (130.0, 60.0, 60.0, 135.0),
    (-5.0, -5.0, 0.0, 15.0),
    (1_439.0, 1_500.0, 1_425.0, 1_440.0),
    (2_000.0, 2_000.0, 1_425.0, 1_440.0),
])
internal func clickAndDragCoverWholeStepsInsideTheDay(first: Double, second: Double, start: Double, end: Double) {
    let day = DateInterval(start: midnight, duration: 86_400)

    let slots = scale.slots(from: first, to: second, snapMinutes: 15, in: day)

    #expect(slots == DateInterval(start: midnight + start * 60, end: midnight + end * 60))
}

/// Both Berlin clock changes of 2026 and a normal day; 09:00 is 8, 10 and 9 hours after midnight.
@Test(arguments: [(3, 29, 8.0), (10, 25, 10.0), (12, 24, 9.0)])
internal func roundTripsOnClockChangeDays(month: Int, day: Int, hoursSinceMidnight: Double) throws {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = try #require(TimeZone(identifier: "Europe/Berlin"))
    let nine = try #require(calendar.date(from: DateComponents(year: 2_026, month: month, day: day, hour: 9)))
    let dayScale = DayScale(dayStart: calendar.startOfDay(for: nine), hourHeight: 54)

    let offset = dayScale.offset(for: nine)

    #expect(offset == hoursSinceMidnight * 54)
    #expect(dayScale.date(atOffset: offset, snapMinutes: 15) == nine)
    // The fixture day keeps its wall-clock times too.
    let standup = Fixtures.entries(on: nine, calendar: calendar).first { $0.id == "standup" }
    #expect(standup?.interval?.start == nine)
}

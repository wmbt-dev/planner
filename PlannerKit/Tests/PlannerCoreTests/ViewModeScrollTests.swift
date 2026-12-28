import Foundation
import PlannerCore
import Testing

private func gregorian(firstWeekday: Int = 2, zone: String = "UTC") throws -> Calendar {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = try #require(TimeZone(identifier: zone))
    calendar.firstWeekday = firstWeekday
    return calendar
}

/// The start of a day written as "2026-12-24".
private func start(_ text: String, in calendar: Calendar) throws -> Date {
    let parts = text.split(separator: "-").compactMap { Int($0) }
    return try #require(calendar.date(from: DateComponents(year: parts.first, month: parts[1], day: parts.last)))
}

// 24 December 2026 is a Thursday, 1 December 2026 a Tuesday, 1 February 2027 a Monday.
@Test(arguments: [
    (ViewMode.agenda, "2026-12-24", 2, "2026-12-24"),
    (.threeDays, "2026-12-24", 2, "2026-12-24"),
    (.week, "2026-12-24", 2, "2026-12-21"),
    (.week, "2026-12-24", 1, "2026-12-20"),
    // The week the month starts in, which begins in the month before.
    (.month, "2026-12-15", 2, "2026-11-30"),
    (.month, "2027-02-10", 2, "2027-02-01"),
    (.year, "2027-06-15", 2, "2027-01-01"),
])
internal func unscrolledPaneStartsWhereTheModePutsTheDay(
    mode: ViewMode,
    shown: String,
    firstWeekday: Int,
    first: String
) throws {
    let calendar = try gregorian(firstWeekday: firstWeekday)

    let result = mode.firstDay(showing: try start(shown, in: calendar), calendar: calendar)

    #expect(result == (try start(first, in: calendar)))
}

@Test(arguments: [
    (ViewMode.agenda, "2026-12-24", 1),
    (.day, "2026-12-24", 1),
    (.threeDays, "2026-12-30", 3),
    // A week from a Wednesday: a scroll settles on any day.
    (.week, "2026-12-23", 7),
    (.month, "2026-11-30", 42),
    (.month, "2026-12-14", 42),
    (.year, "2028-01-01", 366),
])
internal func scrolledPaneShowsWholeStepsFromItsFirstDay(mode: ViewMode, first: String, count: Int) throws {
    let calendar = try gregorian()
    let from = try start(first, in: calendar)

    let days = mode.days(from: from, calendar: calendar)

    #expect(days == (0..<count).compactMap { calendar.date(byAdding: .day, value: $0, to: from) })
}

@Test(arguments: [
    (ViewMode.day, "2026-12-24", 0, "2026-12-24", "UTC"),
    (.agenda, "2026-12-24", 10, "2027-01-03", "UTC"),
    (.week, "2026-12-24", -24, "2026-11-30", "UTC"),
    // The month grid scrolls by weeks, the year view by years.
    (.month, "2026-11-30", 5, "2027-01-04", "UTC"),
    (.month, "2026-11-30", -1, "2026-11-23", "UTC"),
    (.year, "2027-01-01", -3, "2024-01-01", "UTC"),
    // 4 November 2018 has no midnight in São Paulo.
    (.day, "2018-11-04", 1, "2018-11-05", "America/Sao_Paulo"),
    (.day, "2018-11-04", -1, "2018-11-03", "America/Sao_Paulo"),
    (.day, "2018-11-01", 3, "2018-11-04", "America/Sao_Paulo"),
])
internal func scrollStepsCountFromTheAnchorAndBack(
    mode: ViewMode,
    anchor: String,
    index: Int,
    step: String,
    zone: String
) throws {
    let calendar = try gregorian(zone: zone)
    let from = try start(anchor, in: calendar)
    let reached = try start(step, in: calendar)

    #expect(mode.scrollStart(at: index, from: from, calendar: calendar) == reached)
    #expect(mode.scrollIndex(of: reached, from: from, calendar: calendar) == index)
}

@Test(arguments: [
    // Still on screen: stays.
    (ViewMode.week, "2026-12-23", "2026-12-24", "2026-12-24"),
    (.threeDays, "2026-12-22", "2026-12-24", "2026-12-24"),
    // Scrolled off: the first day on screen.
    (.week, "2026-12-25", "2026-12-24", "2026-12-25"),
    (.day, "2026-12-25", "2026-12-24", "2026-12-25"),
    (.agenda, "2026-12-23", "2026-12-24", "2026-12-23"),
    // December is in the middle of the six weeks.
    (.month, "2026-11-30", "2026-12-24", "2026-12-24"),
    (.month, "2026-12-07", "2026-12-24", "2026-12-24"),
    // January is: its first day, though 24 December is still on screen.
    (.month, "2026-12-14", "2026-12-24", "2027-01-01"),
    (.month, "2026-10-26", "2026-12-24", "2026-11-01"),
    (.year, "2027-01-01", "2027-06-15", "2027-06-15"),
    (.year, "2028-01-01", "2027-06-15", "2028-01-01"),
])
internal func settledScrollKeepsTheDayWhileItIsShown(
    mode: ViewMode,
    first: String,
    kept: String,
    settled: String
) throws {
    let calendar = try gregorian()

    let result = mode.settledDay(
        from: try start(first, in: calendar),
        keeping: try start(kept, in: calendar),
        calendar: calendar
    )

    #expect(result == (try start(settled, in: calendar)))
}

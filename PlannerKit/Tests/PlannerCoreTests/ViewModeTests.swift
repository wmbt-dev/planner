import Foundation
import PlannerCore
import Testing

private func utcCalendar(firstWeekday: Int = 2) throws -> Calendar {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = try #require(TimeZone(identifier: "UTC"))
    calendar.firstWeekday = firstWeekday
    return calendar
}

/// Noon of a day written as "2026-12-24".
private func noon(_ text: String) throws -> Date {
    try Date(text + "T12:00:00Z", strategy: .iso8601)
}

// 24 December 2026 is a Thursday.
@Test(arguments: [
    (ViewMode.agenda, "2026-12-24", 2, "2026-12-24", 1),
    (.day, "2026-12-24", 2, "2026-12-24", 1),
    // Over the end of the year.
    (.twoDays, "2026-12-31", 2, "2026-12-31", 2),
    (.threeDays, "2026-12-30", 2, "2026-12-30", 3),
    // Weeks that start on Monday, Sunday and Saturday.
    (.week, "2026-12-24", 2, "2026-12-21", 7),
    (.week, "2026-12-24", 1, "2026-12-20", 7),
    (.week, "2026-12-24", 7, "2026-12-19", 7),
    // The first day of the week is its own week's start.
    (.week, "2026-12-21", 2, "2026-12-21", 7),
    // A week in two years.
    (.week, "2027-01-01", 2, "2026-12-28", 7),
    (.month, "2028-02-10", 2, "2028-02-01", 29),
    (.month, "2026-12-31", 2, "2026-12-01", 31),
    (.year, "2027-06-15", 2, "2027-01-01", 365),
    (.year, "2028-12-31", 2, "2028-01-01", 366),
])
internal func showsTheDaysOfTheMode(
    mode: ViewMode,
    day: String,
    firstWeekday: Int,
    first: String,
    count: Int
) throws {
    let calendar = try utcCalendar(firstWeekday: firstWeekday)
    let start = calendar.startOfDay(for: try noon(first))

    let days = mode.days(showing: try noon(day), calendar: calendar)

    #expect(days == (0..<count).compactMap { calendar.date(byAdding: .day, value: $0, to: start) })
}

@Test(arguments: [
    (ViewMode.agenda, "2026-12-24", 2, "2026-12-26"),
    (.day, "2026-12-31", 1, "2027-01-01"),
    (.twoDays, "2026-12-31", 1, "2027-01-02"),
    (.threeDays, "2026-12-30", 1, "2027-01-02"),
    (.threeDays, "2027-01-02", -1, "2026-12-30"),
    (.week, "2026-12-24", -1, "2026-12-17"),
    (.week, "2026-12-28", 1, "2027-01-04"),
    // February has no 31st.
    (.month, "2027-01-31", 1, "2027-02-28"),
    (.month, "2027-03-31", -1, "2027-02-28"),
    (.month, "2026-12-15", 1, "2027-01-15"),
    // 2029 has no 29 February.
    (.year, "2028-02-29", 1, "2029-02-28"),
    (.year, "2027-06-15", -2, "2025-06-15"),
])
internal func previousAndNextMoveByTheSpanOfTheMode(mode: ViewMode, day: String, steps: Int, moved: String) throws {
    let calendar = try utcCalendar()

    #expect(mode.moved(try noon(day), by: steps, calendar: calendar) == (try noon(moved)))
}

@Test(arguments: [
    (ViewMode.day, 1, ViewMode.twoDays),
    (.twoDays, 1, .threeDays),
    (.week, -1, .threeDays),
    (.month, 1, .year),
    (.day, -1, .agenda),
    // Stops at the ends.
    (.agenda, -1, .agenda),
    (.year, 1, .year),
])
internal func zoomStepsThroughTheModes(mode: ViewMode, steps: Int, zoomed: ViewMode) {
    #expect(mode.zoomed(by: steps) == zoomed)
}

@Test
internal func everyModeIsInTheZoomOrderAndHasACommand() {
    #expect(Set(ViewMode.zoomOrder) == Set(ViewMode.allCases))
    #expect(ViewMode.zoomOrder.count == ViewMode.allCases.count)
    #expect(ShortcutCommand.viewCommands.map(\.viewMode) == ViewMode.zoomOrder)
    #expect(ShortcutCommand.viewCommands.map(\.defaultShortcut.label) == ["⌘1", "⌘2", "⌘3", "⌘4", "⌘5", "⌘6", "⌘7"])
    #expect(ShortcutCommand.today.viewMode == nil)
}

// 1 December 2026 is a Tuesday, 1 February 2027 a Monday.
@Test(arguments: [
    (2_026, 12, 2, 1, 5),
    (2_026, 12, 1, 2, 5),
    (2_026, 12, 7, 3, 5),
    // Four full weeks.
    (2_027, 2, 2, 0, 4),
    (2_027, 2, 1, 1, 5),
    // 1 May 2027 is a Saturday: six rows.
    (2_027, 5, 1, 6, 6),
])
internal func monthIsRowsOfWholeWeeks(year: Int, month: Int, firstWeekday: Int, blanks: Int, rows: Int) throws {
    let calendar = try utcCalendar(firstWeekday: firstWeekday)
    let day = try #require(calendar.date(from: DateComponents(year: year, month: month, day: 15)))

    let weeks = monthWeeks(containing: day, calendar: calendar)

    #expect(weeks.count == rows)
    #expect(weeks.allSatisfy { $0.count == 7 })
    #expect(weeks.joined().prefix { $0 == nil }.count == blanks)
    #expect(weeks.joined().compactMap(\.self) == daysOfMonth(containing: day, calendar: calendar))
}

@Test
internal func yearListsTheStartOfItsMonths() throws {
    let calendar = try utcCalendar()

    let months = monthsOfYear(containing: try noon("2027-06-15"), calendar: calendar)

    #expect(months.map { calendar.component(.month, from: $0) } == Array(1...12))
    #expect(months == months.compactMap { calendar.dateInterval(of: .month, for: $0)?.start })
    #expect(months.allSatisfy { calendar.component(.year, from: $0) == 2_027 })
}

@Test(arguments: [
    (ShortcutCommand.zoomIn, ViewMode.week, ViewMode.threeDays),
    (.zoomOut, .week, .month),
    // The ends stay where they are.
    (.zoomIn, .agenda, .agenda),
    (.zoomOut, .year, .year),
    (.viewDay, .year, .day),
    (.today, .week, .week),
])
internal func zoomMovesOneModeAlongTheOrder(command: ShortcutCommand, from: ViewMode, expected: ViewMode) {
    #expect(command.mode(from: from) == expected)
    #expect(ShortcutCommand.zoomIn.defaultShortcut.label == "⌘=")
    #expect(ShortcutCommand.zoomOut.defaultShortcut.label == "⌘-")
}

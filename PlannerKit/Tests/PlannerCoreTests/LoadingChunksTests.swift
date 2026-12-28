import Foundation
import PlannerCore
import Testing

/// Tuesday 1 December 2026, 00:00 UTC.
private let firstSeconds = 1_796_083_200.0
private let secondsInDay = 86_400.0
private let gridDays = 35

private func day(_ index: Int) -> Date {
    Date(timeIntervalSince1970: firstSeconds + Double(index) * secondsInDay)
}

private func utcCalendar() throws -> Calendar {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = try #require(TimeZone(identifier: "UTC"))
    return calendar
}

@Test(arguments: [
    // The day in focus, then the first day of each week in reading order.
    (0, [0, 7, 14, 21, 28]),
    (16, [14, 7, 21, 0, 28]),
    (34, [28, 21, 14, 7, 0]),
])
internal func aMonthIsReadByWeeksOutwardsFromTheFocus(focus: Int, firstDays: [Int]) throws {
    let days = (0..<gridDays).map(day).reversed()

    let chunks = loadingChunks(Array(days), mode: .month, around: day(focus), calendar: try utcCalendar())

    #expect(chunks.map(\.first) == firstDays.map(day))
    #expect(chunks.allSatisfy { $0.count == 7 })
}

@Test
internal func aYearIsReadByMonthsOutwardsAndShorterModesInOneGo() throws {
    let calendar = try utcCalendar()
    // December 2026 to February 2027, with a day twice.
    let days = (0..<90).map(day) + [day(0)]

    let months = loadingChunks(days, mode: .year, around: day(40), calendar: calendar)
    let week = loadingChunks(days, mode: .week, around: day(40), calendar: calendar)

    #expect(months.map(\.count) == [31, 31, 28])
    #expect(months.map(\.first) == [day(31), day(0), day(62)])
    #expect(week.map(\.count) == [90])
    #expect(loadingChunks([], mode: .day, around: day(0), calendar: calendar).isEmpty)
}

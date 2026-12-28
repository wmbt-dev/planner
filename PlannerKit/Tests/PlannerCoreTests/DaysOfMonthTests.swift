import Foundation
import PlannerCore
import Testing

@Test(arguments: [
    (2_027, 2, "UTC", 28),
    (2_028, 2, "UTC", 29),
    (2_026, 12, "UTC", 31),
    // Clocks change at midnight: 6 September starts at 01:00.
    (2_026, 9, "America/Santiago", 30),
])
internal func listsTheStartOfEveryDay(year: Int, month: Int, zone: String, count: Int) throws {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = try #require(TimeZone(identifier: zone))
    let date = try #require(calendar.date(from: DateComponents(year: year, month: month, day: 15, hour: 12)))

    let days = daysOfMonth(containing: date, calendar: calendar)

    #expect(days.map { calendar.component(.day, from: $0) } == Array(1...count))
    #expect(days.allSatisfy { calendar.component(.month, from: $0) == month })
    #expect(days == days.map { calendar.startOfDay(for: $0) })
}

import Foundation
import PlannerCore
import Testing

private func utcCalendar() throws -> Calendar {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = try #require(TimeZone(identifier: "UTC"))
    return calendar
}

/// "2026-12" or "2026-12-24", at the start of that month or day.
private func date(_ text: String) throws -> Date {
    let parts = text.split(separator: "-").compactMap { Int($0) }
    let day = parts.dropFirst().dropFirst().first
    let components = DateComponents(year: parts[0], month: parts[1], day: day)
    return try #require(try utcCalendar().date(from: components))
}

private func range(_ text: String) throws -> ClosedRange<Date> {
    let ends = text.split(separator: " ").map(String.init)
    return try date(ends[0])...date(ends[1])
}

/// Every range is "first last".
@Test(arguments: [
    // In the middle: nothing to load.
    ("2026-08 2027-04", "2026-12-24 2026-12-31", "2026-08 2027-04"),
    ("2026-08 2027-04", "2026-10-31 2027-02-01", "2026-08 2027-04"),
    // Near the last month: more after it, and the far end goes.
    ("2026-08 2027-04", "2027-03-01 2027-03-03", "2026-11 2027-07"),
    // Near the first month.
    ("2026-08 2027-04", "2026-09-30 2026-10-02", "2026-05 2027-02"),
    // The whole window fits on screen: grows on both sides.
    ("2026-08 2027-04", "2026-08-01 2027-04-01", "2026-04 2027-08"),
    // Jumped far away, from a day some months do not have.
    ("2026-08 2027-04", "2028-01-31 2028-01-31", "2027-09 2028-05"),
])
internal func agendaLoadsMonthsNearTheVisibleDays(
    loaded: String,
    visible: String,
    expected: String
) throws {
    let months = agendaMonths(try range(loaded), showing: try range(visible), calendar: try utcCalendar())

    #expect(try months == range(expected))
}

/// Days are "day" or "day*" with an entry, starting in December 2026; today is the 24th.
@Test(arguments: [
    ([20, 21, 22], [20, 21, 22], ["20", "21", "22"]),
    ([20, 21, 22, 23], [20], ["20", "21-23"]),
    // Today stands alone, with or without entries.
    ([22, 23, 24, 25, 26], [], ["22-23", "24", "25-26"]),
    // A run ends with its month: 32 is 1 January.
    ([30, 31, 32, 33], [], ["30-31", "1-2"]),
])
internal func agendaFoldsDaysWithoutEntries(days: [Int], busy: [Int], expected: [String]) throws {
    let calendar = try utcCalendar()
    let input = try days.map { number in
        let day = try #require(calendar.date(from: DateComponents(year: 2_026, month: 12, day: number)))
        return (day: day, entries: busy.contains(number) ? [TimelineEntry(id: "\(number)", title: "")] : [])
    }

    let items = agendaItems(input, today: try date("2026-12-24"), calendar: calendar)

    let shown = items.map { item in
        let first = calendar.component(.day, from: item.first)
        let last = calendar.component(.day, from: item.last)
        return first == last ? "\(first)" : "\(first)-\(last)"
    }
    #expect(shown == expected)
    #expect(items.filter { !$0.entries.isEmpty }.count == busy.count)
}

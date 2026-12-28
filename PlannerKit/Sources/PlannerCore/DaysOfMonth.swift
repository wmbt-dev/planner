import Foundation

internal let daysPerWeek = 7

/// The month that contains `date` as rows of one week each, starting on the calendar's first weekday.
/// A cell outside the month is `nil`.
public func monthWeeks(containing date: Date, calendar: Calendar) -> [[Date?]] {
    let days = daysOfMonth(containing: date, calendar: calendar)
    guard let first = days.first else {
        return []
    }
    let blanks = (calendar.component(.weekday, from: first) - calendar.firstWeekday + daysPerWeek) % daysPerWeek
    var cells = Array(repeating: Date?.none, count: blanks) + days
    cells += Array(repeating: nil, count: (daysPerWeek - cells.count % daysPerWeek) % daysPerWeek)
    return stride(from: 0, to: cells.count, by: daysPerWeek).map { Array(cells[$0..<$0 + daysPerWeek]) }
}

/// The start of every day in the month that contains `date`.
public func daysOfMonth(containing date: Date, calendar: Calendar) -> [Date] {
    guard let first = calendar.dateInterval(of: .month, for: date)?.start,
          let count = calendar.range(of: .day, in: .month, for: date)?.count else {
        return []
    }
    return (0..<count).compactMap { offset in
        // Not every day starts at the same hour: a clock change can skip midnight.
        calendar.date(byAdding: .day, value: offset, to: first).map { calendar.startOfDay(for: $0) }
    }
}

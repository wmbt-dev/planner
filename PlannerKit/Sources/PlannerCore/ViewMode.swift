import Foundation

/// How much time the main pane shows.
public enum ViewMode: String, Sendable, CaseIterable, Codable {
    case agenda = "agenda"
    case day = "day"
    case month = "month"
    case threeDays = "three_days"
    case twoDays = "two_days"
    case week = "week"
    case year = "year"

    /// From the least time on screen to the most: the order of the switcher and of pinching.
    public static let zoomOrder: [Self] = [.agenda, .day, .twoDays, .threeDays, .week, .month, .year]
    private static let threeDayCount = 3
    private static let twoDayCount = 2

    /// The name in the switcher.
    public var title: String {
        switch self {
        case .agenda:
            "Agenda"

        case .day:
            "Day"

        case .twoDays:
            "2 Days"

        case .threeDays:
            "3 Days"

        case .week:
            "Week"

        case .month:
            "Month"

        case .year:
            "Year"
        }
    }

    /// What Previous and Next move by.
    private var step: (unit: Calendar.Component, count: Int) {
        switch self {
        case .agenda, .day:
            (.day, 1)

        case .twoDays:
            (.day, Self.twoDayCount)

        case .threeDays:
            (.day, Self.threeDayCount)

        case .week:
            (.weekOfYear, 1)

        case .month:
            (.month, 1)

        case .year:
            (.year, 1)
        }
    }

    /// The start of every day on screen while `day` is shown: the day itself, two or three days from it,
    /// or the week, month or year around it. The week starts on the calendar's first weekday.
    public func days(showing day: Date, calendar: Calendar) -> [Date] {
        switch self {
        case .agenda, .day:
            return [calendar.startOfDay(for: day)]

        case .twoDays:
            return consecutiveDays(Self.twoDayCount, from: day, calendar: calendar)

        case .threeDays:
            return consecutiveDays(Self.threeDayCount, from: day, calendar: calendar)

        case .week:
            let start = calendar.dateInterval(of: .weekOfYear, for: day)?.start ?? day
            return consecutiveDays(daysPerWeek, from: start, calendar: calendar)

        case .month:
            return daysOfMonth(containing: day, calendar: calendar)

        case .year:
            return monthsOfYear(containing: day, calendar: calendar)
                .flatMap { daysOfMonth(containing: $0, calendar: calendar) }
        }
    }

    /// The day to show after `steps` presses of Next, or of Previous when negative.
    /// A day the target month lacks becomes its last one.
    public func moved(_ day: Date, by steps: Int, calendar: Calendar) -> Date {
        calendar.date(byAdding: step.unit, value: step.count * steps, to: day) ?? day
    }

    /// The mode `steps` further out in `zoomOrder`, or further in when negative; stops at either end.
    public func zoomed(by steps: Int) -> Self {
        let order = Self.zoomOrder
        let index = (order.firstIndex(of: self) ?? 0) + steps
        return order[min(max(index, 0), order.count - 1)]
    }
}

/// The start of every month in the year that contains `date`.
public func monthsOfYear(containing date: Date, calendar: Calendar) -> [Date] {
    guard let first = calendar.dateInterval(of: .year, for: date)?.start,
          let count = calendar.range(of: .month, in: .year, for: date)?.count else {
        return []
    }
    return (0..<count).compactMap { calendar.date(byAdding: .month, value: $0, to: first) }
}

internal func consecutiveDays(_ count: Int, from day: Date, calendar: Calendar) -> [Date] {
    let first = calendar.startOfDay(for: day)
    return (0..<count).compactMap { offset in
        calendar.date(byAdding: .day, value: offset, to: first).map { calendar.startOfDay(for: $0) }
    }
}

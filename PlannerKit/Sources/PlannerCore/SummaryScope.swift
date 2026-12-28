import Foundation

/// How much time a summary covers.
public enum SummaryScope: Sendable, Hashable, CaseIterable {
    case today
    case tomorrow
    case week

    /// The name of the command that asks for it.
    public var title: String {
        switch self {
        case .today:
            "Summarise Today"

        case .tomorrow:
            "Summarise Tomorrow"

        case .week:
            "Summarise This Week"
        }
    }

    /// The start of each day the scope covers at `now`. The week is today and what is left of the calendar week:
    /// the days before today are behind the user.
    public func days(at now: Date, calendar: Calendar) -> [Date] {
        let today = calendar.startOfDay(for: now)
        let tomorrow = calendar.date(byAdding: .day, value: 1, to: today) ?? today
        switch self {
        case .today:
            return [today]

        case .tomorrow:
            return [tomorrow]

        case .week:
            let end = calendar.dateInterval(of: .weekOfYear, for: now)?.end ?? tomorrow
            var days: [Date] = []
            var day = today
            while day < end {
                days.append(day)
                guard let next = calendar.date(byAdding: .day, value: 1, to: day) else {
                    break
                }
                day = next
            }
            return days
        }
    }
}

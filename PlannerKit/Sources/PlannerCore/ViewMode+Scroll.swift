import Foundation

extension ViewMode {
    /// Week rows of the month grid on screen at once.
    public static let monthRows = 6
    private static let noonHour = 12
    private static let halves = 2

    /// What the main pane scrolls by: a day column, a week row or a year.
    private var scrollUnit: Calendar.Component {
        switch self {
        case .agenda, .day, .threeDays, .twoDays, .week:
            .day

        case .month:
            .weekOfYear

        case .year:
            .year
        }
    }

    /// The first day on screen when `day` is shown and nothing was scrolled: the day itself, the start of its week,
    /// of the week its month starts in, or of its year.
    public func firstDay(showing day: Date, calendar: Calendar) -> Date {
        func start(of unit: Calendar.Component, _ date: Date) -> Date {
            calendar.dateInterval(of: unit, for: date)?.start ?? calendar.startOfDay(for: date)
        }
        switch self {
        case .agenda, .day, .threeDays, .twoDays:
            return calendar.startOfDay(for: day)

        case .week:
            return start(of: .weekOfYear, day)

        case .month:
            return start(of: .weekOfYear, start(of: .month, day))

        case .year:
            return start(of: .year, day)
        }
    }

    /// The start of every day on screen when `first` is the first of them, wherever a scroll settled:
    /// the day columns from it, six weeks of the month grid, or its year.
    public func days(from first: Date, calendar: Calendar) -> [Date] {
        switch self {
        case .agenda, .day, .threeDays, .twoDays, .year:
            days(showing: first, calendar: calendar)

        case .week:
            consecutiveDays(daysPerWeek, from: first, calendar: calendar)

        case .month:
            consecutiveDays(daysPerWeek * Self.monthRows, from: first, calendar: calendar)
        }
    }

    /// The start of the scroll step `index` steps after the one that starts at `anchor`, or before it when negative.
    public func scrollStart(at index: Int, from anchor: Date, calendar: Calendar) -> Date {
        calendar.startOfDay(for: calendar.date(byAdding: scrollUnit, value: index, to: anchor) ?? anchor)
    }

    /// How many scroll steps the step that starts at `first` is after the one that starts at `anchor`.
    public func scrollIndex(of first: Date, from anchor: Date, calendar: Calendar) -> Int {
        // From noon to noon: a day whose midnight a clock change skips starts an hour late.
        func noon(_ date: Date) -> Date {
            calendar.date(bySettingHour: Self.noonHour, minute: 0, second: 0, of: date) ?? date
        }
        return calendar.dateComponents([scrollUnit], from: noon(anchor), to: noon(first)).value(for: scrollUnit) ?? 0
    }

    /// The day to select once a scroll settled with `first` as the first day on screen: `day` while it is still
    /// shown, otherwise the first day. In the month grid, the first day of the month in the middle of the screen,
    /// unless `day` is in that month.
    public func settledDay(from first: Date, keeping day: Date, calendar: Calendar) -> Date {
        let shown = days(from: first, calendar: calendar)
        guard self == .month else {
            return shown.contains(calendar.startOfDay(for: day)) ? day : first
        }
        let middle = shown.isEmpty ? first : shown[shown.count / Self.halves]
        if calendar.isDate(day, equalTo: middle, toGranularity: .month) {
            return day
        }
        return calendar.dateInterval(of: .month, for: middle)?.start ?? middle
    }
}

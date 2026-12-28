import Foundation

/// The link a widget opens the app with: `planner://day/2026-12-26`. See `EntryLink` for the link to one entry.
public enum DayLink {
    /// The scheme of the app's links, declared in the app's `Info.plist`. Planner Dev has one of its own, so the
    /// two apps installed side by side do not take each other's links.
    internal static let scheme = WidgetShare.isDev ? "planner-dev" : "planner"
    private static let host = "day"
    /// Year, month and day.
    private static let partCount = 3

    /// The link to the day of `date`.
    public static func url(for date: Date, calendar: Calendar) -> URL? {
        let day = calendar.dateComponents([.year, .month, .day], from: date)
        return URL(string: "\(scheme)://\(host)/\(day.year ?? 0)-\(day.month ?? 0)-\(day.day ?? 0)")
    }

    /// The start of the day `url` names, or `nil` when it is not a day link.
    public static func day(from url: URL, calendar: Calendar) -> Date? {
        let parts = url.lastPathComponent.split(separator: "-").compactMap { Int($0) }
        guard url.scheme == scheme, url.host() == host, parts.count == partCount else {
            return nil
        }
        let day = DateComponents(year: parts.first, month: parts[1], day: parts.last)
        // `date(from:)` would turn month 13 into the next January.
        guard day.isValidDate(in: calendar) else {
            return nil
        }
        return calendar.date(from: day)
    }
}

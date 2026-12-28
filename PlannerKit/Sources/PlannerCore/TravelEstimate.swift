import Foundation

/// How long it takes to get to an event, and how that is worded.
public struct TravelEstimate: Sendable, Hashable, Codable {
    /// The user defaults key of the Travel Time setting; off until the user turns it on.
    public static let isOnKey = "showsTravelTime"
    /// Seconds an answer is good for: traffic changes.
    public static let refreshInterval = 900.0
    private static let minute = 60.0

    /// The seconds on the way.
    public let seconds: TimeInterval
    /// How the user travels.
    public let mode: TravelMode
    /// When the map says to leave, which for transit follows the timetable; `nil` when it did not say.
    public let departure: Date?

    /// The way in whole minutes, rounded up, as seconds.
    private var way: TimeInterval {
        (seconds / Self.minute).rounded(.up) * Self.minute
    }

    /// An estimate of `seconds` on the way by `mode`, leaving at `departure`.
    public init(seconds: TimeInterval, mode: TravelMode, departure: Date? = nil) {
        self.seconds = seconds
        self.mode = mode
        self.departure = departure
    }

    /// Whether an event is one to travel to at `now`: it has a time, and has not started.
    public static func isShown(start: Date, isAllDay: Bool, now: Date) -> Bool {
        !isAllDay && start > now
    }

    /// When to be at an event that starts at `start` to be there `minutesEarly` before.
    public static func arrival(start: Date, minutesEarly: Int) -> Date {
        start.addingTimeInterval(-Double(minutesEarly) * minute)
    }

    /// Where the card of a way starts on the hour grid, in points from the top of the day: at `leave`, the time
    /// to leave, or `shortest` above `event`, the top of the event, when the way is shorter than that; no higher
    /// than `ceiling`, where the entry above ends. `nil` when the entry above leaves less room than `shortest`.
    public static func cardTop(leave: Double, event: Double, ceiling: Double, shortest: Double) -> Double? {
        let highest = max(ceiling, 0)
        return event - highest >= shortest ? max(min(leave, event - shortest), highest) : nil
    }

    /// When to leave to be there at `start`: the map's own departure, unless it would be too late to make it.
    public func leave(arriving start: Date) -> Date {
        let latest = start.addingTimeInterval(-way)
        return departure.map { min($0, latest) } ?? latest
    }

    /// The line under the map in its two halves, such as "25 min by car" and "leave by 14:35 · arrive 15:00", to
    /// be there at `start`.
    /// The way is counted in whole minutes, rounded up; the time to leave is the map's when it gave one;
    /// "leave now" once the moment to leave has come. Without `namesLeave` the time to leave is left out, for
    /// where it stands beside the line.
    public func parts(
        arriving start: Date,
        now: Date,
        locale: Locale = .autoupdatingCurrent,
        timeZone: TimeZone = .autoupdatingCurrent,
        namesLeave: Bool = true
    ) -> (way: String, times: String) {
        let length = Duration.seconds(way)
            .formatted(.units(allowed: [.hours, .minutes], width: .abbreviated).locale(locale))
        let leave = leave(arriving: start)
        let time = Date.FormatStyle(date: .omitted, time: .shortened, locale: locale, timeZone: timeZone)
        // Leaving when the line says, not the moment to be there: a tram may get in before it.
        let arrive = "arrive \(max(leave, now).addingTimeInterval(way).formatted(time))"
        if leave <= now {
            return ("\(length) \(mode.phrase)", "leave now · \(arrive)")
        }
        return ("\(length) \(mode.phrase)", namesLeave ? "leave by \(leave.formatted(time)) · \(arrive)" : arrive)
    }

    /// Both halves of `parts` as one line.
    public func line(
        arriving start: Date,
        now: Date,
        locale: Locale = .autoupdatingCurrent,
        timeZone: TimeZone = .autoupdatingCurrent
    ) -> String {
        let parts = parts(arriving: start, now: now, locale: locale, timeZone: timeZone)
        return "\(parts.way) · \(parts.times)"
    }
}

import Foundation

/// Shortest stretch without entries that the agenda rail names as free, in seconds.
private let shortestFreeGap: TimeInterval = 2_700

/// A row of the agenda rail, the compact timeline of one day.
public enum AgendaRailRow: Sendable, Hashable, Identifiable {
    /// A timed entry.
    case entry(TimelineEntry)
    /// A stretch between entries with nothing in it.
    case free(DateInterval)
    /// The current time.
    case now

    public var id: String {
        switch self {
        case let .entry(entry):
            "entry-\(entry.id)"

        case let .free(gap):
            "free-\(gap.start.timeIntervalSince1970)"

        case .now:
            "now"
        }
    }
}

/// The rows of the agenda rail for `day`: its timed entries in order of start, untimed ones left out.
///
/// A free row stands between two entries when the latest end so far is 45 minutes or more before the next start.
/// When `now` is in `day`, one now row stands before the first entry that starts after it, last when there is none.
public func agendaRailRows(_ entries: [TimelineEntry], on day: DateInterval, now: Date) -> [AgendaRailRow] {
    let timed = entries
        .compactMap { entry in entry.isAllDay ? nil : entry.interval.map { (entry: entry, interval: $0) } }
        .sorted { ($0.interval.start, $0.entry.title) < ($1.interval.start, $1.entry.title) }
    var rows: [AgendaRailRow] = []
    var needsNow = now >= day.start && now < day.end
    var latestEnd: Date?
    for (entry, interval) in timed {
        if needsNow, interval.start > now {
            rows.append(.now)
            needsNow = false
        }
        if let latestEnd, interval.start.timeIntervalSince(latestEnd) >= shortestFreeGap {
            rows.append(.free(DateInterval(start: latestEnd, end: interval.start)))
        }
        rows.append(.entry(entry))
        latestEnd = max(latestEnd ?? interval.end, interval.end)
    }
    return needsNow ? rows + [.now] : rows
}

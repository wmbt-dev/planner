import Foundation

/// What the Mac's menu bar item shows of today at one moment.
public struct MenuBarDay: Sendable, Hashable {
    /// What is left of today, as the large widget lists it: see `WidgetDay`.
    public let rows: [TimelineEntry]
    /// Entries that are left but not listed.
    public let moreCount: Int
    /// The meeting the Join button opens, or `nil` when none that is on or still to come has a link.
    public let join: TimelineEntry?

    /// Picks from `entries`, the entries of today, what the menu bar item shows at `now`.
    public init(_ entries: [TimelineEntry], at now: Date) {
        let day = WidgetDay(entries, at: now, size: .large)
        rows = day.rows
        moreCount = day.moreCount
        join = Self.joinTarget(entries, at: now)
    }

    /// The meeting to join at `now`: the one that is on, the latest to have started when several are, or else
    /// the next to start. Only an event with a link counts, not one that is hidden, all-day or over.
    public static func joinTarget(_ entries: [TimelineEntry], at now: Date) -> TimelineEntry? {
        let meetings = entries
            .compactMap { entry -> (entry: TimelineEntry, start: Date)? in
                guard entry.kind == .event, !entry.isHidden, !entry.isAllDay, entry.callURL != nil,
                      let interval = entry.interval, interval.end > now else {
                    return nil
                }
                return (entry, interval.start)
            }
            .sorted { ($0.start, $0.entry.title) < ($1.start, $1.entry.title) }
        return (meetings.last { $0.start <= now } ?? meetings.first)?.entry
    }
}

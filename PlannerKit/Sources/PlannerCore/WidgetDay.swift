import Foundation

/// What a widget shows of today at one moment.
public struct WidgetDay: Sendable, Hashable {
    /// The next entries with a time, in start order, then those without one (not in the small widget), as many
    /// as the size lists.
    public let rows: [TimelineEntry]
    /// Entries without a time: all-day events and open reminders due on the day or overdue.
    public let allDayCount: Int
    /// What is left today: events that have not ended and open reminders, with a time or without.
    public let leftCount: Int
    /// Entries that are left but not listed.
    public let moreCount: Int
    /// The wombat's mood when nothing is listed and nothing is left: calm on a day without entries, else happy.
    public let mood: WombatMood?

    /// Picks from `entries`, the entries of today, what a widget of `size` shows at `now`.
    ///
    /// Hidden entries and ticked reminders are left out. An event is left until it ends; an open reminder
    /// stays all day, since it is still to do. The Lock Screen rectangle lists events only.
    public init(_ entries: [TimelineEntry], at now: Date, size: WidgetSize) {
        let shown = entries.filter { !$0.isHidden && !$0.isCompleted }
        let untimed = shown.filter { $0.interval == nil }
        let timed = shown
            .filter { entry in
                entry.interval.map { entry.kind == .reminder || $0.end > now } ?? false
            }
            .sorted { ($0.interval?.start ?? now, $0.title) < ($1.interval?.start ?? now, $1.title) }
        let listed = size == .lockRectangular ? timed.filter { $0.kind == .event } : timed
        rows = Array((size == .lockRectangular || size == .small ? listed : listed + untimed).prefix(size.rowCount))
        allDayCount = untimed.count
        leftCount = timed.count + untimed.count { $0.kind == .reminder }
        moreCount = timed.count + untimed.count - rows.count
        let isDone = rows.isEmpty && leftCount == 0
        mood = isDone ? (entries.contains { !$0.isHidden } ? .allDone : .nothingPlanned) : nil
    }
}

/// The moments after `now` and before `end` at which a widget changes: an event ends and leaves the list.
public func widgetReloads(_ entries: [TimelineEntry], after now: Date, before end: Date) -> [Date] {
    let ends = entries
        .filter { $0.kind == .event && !$0.isHidden }
        .compactMap { $0.interval?.end }
        .filter { $0 > now && $0 < end }
    return Set(ends).sorted()
}

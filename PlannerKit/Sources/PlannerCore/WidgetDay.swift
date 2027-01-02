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
    /// A reminder of `ticked`, the reminders by id with the moment the widget ticked each, is listed for a moment
    /// more, ticked, and is no longer counted: see `JustCompleted`.
    public init(_ entries: [TimelineEntry], at now: Date, size: WidgetSize, ticked: [String: Date] = [:]) {
        let shown = entries.filter { entry in
            !entry.isHidden && (!entry.isCompleted
                || JustCompleted.shows(tickedAt: ticked[ReminderItem.id(ofEntryID: entry.id)], at: now))
        }
        let untimed = shown.filter { $0.interval == nil }
        let timed = shown
            .filter { entry in
                entry.interval.map { entry.kind == .reminder || $0.end > now } ?? false
            }
            .sorted { ($0.interval?.start ?? now, $0.title) < ($1.interval?.start ?? now, $1.title) }
        let listed = size == .lockRectangular ? timed.filter { $0.kind == .event } : timed
        rows = Array((size == .lockRectangular || size == .small ? listed : listed + untimed).prefix(size.rowCount))
        allDayCount = untimed.count { !$0.isCompleted }
        leftCount = timed.count { !$0.isCompleted } + untimed.count { $0.kind == .reminder && !$0.isCompleted }
        moreCount = (timed + untimed).count { !$0.isCompleted } - rows.count { !$0.isCompleted }
        let isDone = rows.isEmpty && leftCount == 0
        mood = isDone ? (entries.contains { !$0.isHidden } ? .allDone : .nothingPlanned) : nil
    }
}

/// `entries`, those of today, with the reminders of `ticked` that they lack, as entries without a time: one that
/// was overdue when the widget ticked it is on no day any more, and is still listed for its moment. Each where
/// `dayEntries` had it before the tick, among the reminders in due order and then by title, under the id it had.
public func widgetEntries(_ entries: [TimelineEntry], ticked: [ReminderItem], calendar: Calendar) -> [TimelineEntry] {
    let read = Set(entries.map { ReminderItem.id(ofEntryID: $0.id) })
    var merged = entries
    for item in ticked where item.isCompleted && !read.contains(item.id) {
        guard let due = item.due.flatMap({ dueDate(of: $0, calendar: calendar) })?.timeIntervalSince1970 else {
            continue
        }
        let index = merged.firstIndex { other in
            // The id of a reminder's entry ends in its due moment.
            let otherDue = other.id.lastIndex(of: "@").flatMap { Double(other.id[other.id.index(after: $0)...]) }
            return other.kind == .reminder && otherDue.map { ($0, other.title) > (due, item.title) } ?? false
        }
        merged.insert(
            TimelineEntry(
                id: "\(item.id)@\(due)",
                title: item.title,
                kind: .reminder,
                calendarIDs: [item.calendarID],
                isCompleted: true
            ),
            at: index ?? merged.count
        )
    }
    return merged
}

/// The moments after `now` and before `end` at which a widget changes: an event ends and leaves the list, and
/// so does a reminder of `ticked` a moment after it was ticked, see `JustCompleted`.
public func widgetReloads(
    _ entries: [TimelineEntry],
    after now: Date,
    before end: Date,
    ticked: [String: Date] = [:]
) -> [Date] {
    let ends = entries
        .filter { $0.kind == .event && !$0.isHidden }
        .compactMap { $0.interval?.end }
    let leaves = ticked.values.map { $0.addingTimeInterval(JustCompleted.delay) }
    return Set((ends + leaves).filter { $0 > now && $0 < end }).sorted()
}

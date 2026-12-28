import Foundation

/// Entries the timeline shows for `set`. An entry survives when at least one of its source calendars is in the set,
/// so a merged duplicate stays visible while any copy does. Hidden entries survive only when `showsHidden` is on.
public func visibleEntries(_ entries: [TimelineEntry], in set: CalendarSet, showsHidden: Bool) -> [TimelineEntry] {
    entries.filter { entry in
        (showsHidden || !entry.isHidden) && entry.calendarIDs.contains(where: set.calendarIDs.contains)
    }
}

/// Whether the Join button shows: from `leadTime` seconds before the start until the end.
public func offersJoin(_ entry: TimelineEntry, now: Date, leadTime: TimeInterval) -> Bool {
    guard entry.joinService != nil, let interval = entry.interval else {
        return false
    }
    return now >= interval.start.addingTimeInterval(-leadTime) && now < interval.end
}

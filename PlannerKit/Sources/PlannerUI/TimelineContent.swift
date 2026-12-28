import Foundation
import PlannerCore

/// Everything the canvas draws, derived once per model change so scrolling, dragging and the clock never recompute it.
@MainActor
internal struct TimelineContent {
    private static let secondsPerDay = 86_400.0

    internal let day: DateInterval
    internal let scale: DayScale
    /// Untimed and all-day entries, for the strip.
    internal let strip: [TimelineItem]
    /// Timed entries, for the rail.
    internal let blocks: [TimelineBlock]

    /// The content of `date`, one of the days on screen.
    internal init(model: DayModel, day date: Date, calendar: Calendar, hourHeight: Double) {
        day = calendar.dateInterval(of: .day, for: date)
            ?? DateInterval(start: calendar.startOfDay(for: date), duration: Self.secondsPerDay)
        scale = DayScale(dayStart: day.start, hourHeight: hourHeight)
        let visible = model.visible(on: date)
        let timed = visible.filter { $0.interval != nil && !$0.isAllDay }
        let placements = Dictionary(packColumns(timed).map { ($0.entryID, $0) }) { first, _ in first }
        let activeIDs = model.effectiveSet?.calendarIDs ?? []
        func item(_ entry: TimelineEntry) -> TimelineItem {
            TimelineItem(entry: entry, calendars: model.calendars, activeIDs: activeIDs)
        }

        strip = visible.filter { $0.interval == nil || $0.isAllDay }.map(item)
        blocks = timed.compactMap { [day, scale] entry in
            guard let interval = entry.interval, let placement = placements[entry.id] else {
                return nil
            }
            return TimelineBlock(item: item(entry), interval: interval, placement: placement, scale: scale, day: day)
        }
    }
}

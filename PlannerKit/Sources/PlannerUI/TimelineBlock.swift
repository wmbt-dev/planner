import Foundation
import PlannerCore

/// A timed entry with its place on the rail.
internal struct TimelineBlock: Equatable, Identifiable {
    private static let shortestShare = 0.25
    /// Half an hour plus a margin for rounding.
    private static let compactShare = 0.51

    internal let item: TimelineItem
    internal let placement: ColumnPlacement
    internal let top: Double
    internal let height: Double
    /// Distance from the entry's start to `top`; above zero only when the entry began before this day.
    internal let hiddenTop: Double
    /// Up to half an hour there is room for one line of text only.
    internal let isCompact: Bool

    internal var id: String {
        item.id
    }

    internal init(
        item: TimelineItem,
        interval: DateInterval,
        placement: ColumnPlacement,
        scale: DayScale,
        day: DateInterval
    ) {
        let start = scale.offset(for: interval.start)
        let end = scale.offset(for: min(interval.end, day.end))
        self.item = item
        self.placement = placement
        top = max(start, 0)
        // shortcut: shorter entries draw 15 minutes tall and can touch the next one, fix in packColumns if it shows.
        height = max(end - top, scale.hourHeight * Self.shortestShare)
        hiddenTop = top - start
        isCompact = height < scale.hourHeight * Self.compactShare
    }
}

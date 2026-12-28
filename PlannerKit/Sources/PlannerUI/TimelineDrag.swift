import Foundation
import Observation
import PlannerCore

/// The drag in progress. Only the drop preview reads `target`, so a moving drag redraws nothing else.
@MainActor
@Observable
internal final class TimelineDrag {
    internal static let snapMinutes = 15
    private static let secondsPerMinute = 60.0
    /// Length given to a reminder that had no time.
    internal static let defaultDuration = 1_800.0

    /// Where the entry would land, or `nil` when nothing is over the rail.
    internal private(set) var target: DateInterval?
    /// Where a click on the empty grid started a new event, which is typed there; `nil` when none is.
    internal var draft: DateInterval?
    /// The preview names the end time: an event is being resized by its bottom edge.
    internal private(set) var labelsEnd = false
    /// Distance from the entry's start to the point where it was picked up.
    @ObservationIgnored internal var grabOffset = 0.0

    /// The snapped time for `entry` when the pointer is at `offset` on the rail, kept inside `day`.
    internal func landing(
        of entry: TimelineEntry,
        at offset: Double,
        scale: DayScale,
        day: DateInterval
    ) -> DateInterval {
        let snapped = scale.date(atOffset: offset - grabOffset, snapMinutes: Self.snapMinutes)
        let latest = day.end.addingTimeInterval(-Double(Self.snapMinutes) * Self.secondsPerMinute)
        return DateInterval(
            start: min(max(snapped, day.start), latest),
            duration: (entry.isAllDay ? nil : entry.interval?.duration) ?? Self.defaultDuration
        )
    }

    internal func show(_ interval: DateInterval?) {
        show(interval, labelsEnd: false)
    }

    internal func show(_ interval: DateInterval?, labelsEnd: Bool) {
        if self.labelsEnd != labelsEnd {
            self.labelsEnd = labelsEnd
        }
        // The pointer moves far more often than the snapped time changes.
        if target != interval {
            target = interval
        }
    }

    deinit {
        // Nothing to release; SwiftLint's required_deinit wants it stated.
    }
}

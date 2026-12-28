import Foundation

/// Maps time to a vertical offset on the day canvas and back.
public struct DayScale: Sendable, Hashable {
    private static let secondsPerHour = 3_600.0
    private static let secondsPerMinute = 60.0

    /// Midnight that starts the day.
    public let dayStart: Date
    /// Points per hour.
    public let hourHeight: Double

    public init(dayStart: Date, hourHeight: Double) {
        self.dayStart = dayStart
        self.hourHeight = hourHeight
    }

    /// Offset in points from the top of the day for `date`.
    public func offset(for date: Date) -> Double {
        date.timeIntervalSince(dayStart) / Self.secondsPerHour * hourHeight
    }

    /// Height in points of a duration in seconds.
    public func height(for duration: TimeInterval) -> Double {
        duration / Self.secondsPerHour * hourHeight
    }

    /// The time at `offset` points from the top of the day, rounded to `snapMinutes`.
    public func date(atOffset offset: Double, snapMinutes: Int) -> Date {
        let step = Double(max(snapMinutes, 1)) * Self.secondsPerMinute
        let seconds = offset / hourHeight * Self.secondsPerHour
        return dayStart.addingTimeInterval((seconds / step).rounded() * step)
    }

    /// The grid steps that a click or a drag on the empty grid covers: from the start of the step under the
    /// upper point to the end of the step under the lower one. A click, with both points the same, covers one
    /// step. The steps stay inside `day`, so a point past an edge counts as the first or last step.
    public func slots(from first: Double, to second: Double, snapMinutes: Int, in day: DateInterval) -> DateInterval {
        let step = Double(max(snapMinutes, 1)) * Self.secondsPerMinute
        func slotStart(_ offset: Double) -> Date {
            let seconds = offset / hourHeight * Self.secondsPerHour
            let start = dayStart.addingTimeInterval((seconds / step).rounded(.down) * step)
            return min(max(start, day.start), day.end - step)
        }
        return DateInterval(start: slotStart(min(first, second)), end: slotStart(max(first, second)) + step)
    }
}

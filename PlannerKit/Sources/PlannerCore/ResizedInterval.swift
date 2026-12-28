import Foundation

/// `interval` with its start (`movingStart`) or its end dragged to `date`, never shorter than `minimum`.
public func resized(
    _ interval: DateInterval,
    movingStart: Bool,
    to date: Date,
    minimum: TimeInterval
) -> DateInterval {
    if movingStart {
        return DateInterval(start: min(date, interval.end.addingTimeInterval(-minimum)), end: interval.end)
    }
    return DateInterval(start: interval.start, end: max(date, interval.start.addingTimeInterval(minimum)))
}

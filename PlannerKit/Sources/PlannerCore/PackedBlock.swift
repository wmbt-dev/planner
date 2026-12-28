import Foundation

/// A timed entry while `packColumns` places it.
internal struct PackedBlock {
    /// Shortest time a block takes up, in seconds (15 minutes).
    private static let minimumDuration: TimeInterval = 900

    internal let id: String
    internal let start: Date
    internal let end: Date
    internal var column = 0

    internal init?(_ entry: TimelineEntry) {
        guard let interval = entry.interval else {
            return nil
        }
        id = entry.id
        start = interval.start
        end = max(interval.end, interval.start.addingTimeInterval(Self.minimumDuration))
    }

    internal func overlaps(_ other: Self) -> Bool {
        end > other.start && start < other.end
    }
}

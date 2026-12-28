import Foundation

/// What the user changed on an entry. Kept apart from the entries, so it survives a reload.
public struct EntryEdit: Sendable, Hashable {
    public var isHidden: Bool
    public var isCompleted: Bool
    /// Where the entry was moved to, or `nil` when it was not moved.
    public var interval: DateInterval?

    /// An edit that changes nothing on `entry` yet.
    public init(of entry: TimelineEntry) {
        isHidden = entry.isHidden
        isCompleted = entry.isCompleted
    }
}

/// The entries of `day` with the user's edits, keyed by entry id, on top.
/// An event over several days that was moved off `day` is left out.
public func editedEntries(
    _ entries: [TimelineEntry],
    edits: [String: EntryEdit],
    on day: DateInterval
) -> [TimelineEntry] {
    entries.compactMap { original in
        guard let edit = edits[original.id] else {
            return original
        }
        var entry = original
        entry.isHidden = edit.isHidden
        entry.isCompleted = edit.isCompleted
        entry.interval = edit.interval ?? entry.interval
        return entry.interval.map { isShown($0, on: day) } ?? true ? entry : nil
    }
}

import Foundation

/// Which column an entry takes among the entries it overlaps.
public struct ColumnPlacement: Sendable, Hashable {
    public let entryID: String
    /// Zero-based column.
    public let column: Int
    /// Number of columns in the entry's overlap group.
    public let columnCount: Int

    public init(entryID: String, column: Int, columnCount: Int) {
        self.entryID = entryID
        self.column = column
        self.columnCount = columnCount
    }
}

/// Packs timed entries into side-by-side columns so overlapping entries do not cover each other.
/// Untimed entries get no placement.
///
/// Each entry, in start order, takes the lowest column free among the entries it overlaps. Entries that only touch do
/// not overlap. Equal starts are ordered by end, then id, so the result does not depend on the input order.
/// Entries connected by a chain of overlaps share one `columnCount`, so their columns line up.
///
/// An entry shorter than 15 minutes, including a zero-length one, is packed as if it lasted 15 minutes: its block is
/// drawn taller than its duration, and must not cover the next one.
public func packColumns(_ entries: [TimelineEntry]) -> [ColumnPlacement] {
    let blocks = entries.compactMap(PackedBlock.init).sorted { ($0.start, $0.end, $0.id) < ($1.start, $1.end, $1.id) }
    var groups: [[PackedBlock]] = []
    var groupEnd = Date.distantPast
    for var block in blocks {
        // Blocks come in start order, so one that starts after everything so far has ended opens a new group.
        if block.start >= groupEnd {
            groups.append([])
        }
        let taken = Set(groups[groups.count - 1].filter(block.overlaps).map(\.column))
        block.column = (0...).first { !taken.contains($0) } ?? 0
        groups[groups.count - 1].append(block)
        groupEnd = max(groupEnd, block.end)
    }
    return groups.flatMap { group in
        let columnCount = (group.map(\.column).max() ?? 0) + 1
        return group.map { ColumnPlacement(entryID: $0.id, column: $0.column, columnCount: columnCount) }
    }
}

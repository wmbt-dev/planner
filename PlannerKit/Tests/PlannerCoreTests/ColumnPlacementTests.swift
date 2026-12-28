import Foundation
import PlannerCore
import Testing

/// Entries read "id start-end" in minutes; the expected placements read "id column/columnCount", in start order.
@Test(arguments: [
    ("", ""),
    // Partial overlap.
    ("a 0-90, b 30-60", "a 0/2, b 1/2"),
    // Touching entries do not overlap.
    ("a 0-30, b 30-60", "a 0/1, b 0/1"),
    // Equal starts go by end, then id.
    ("a 0-60, b 0-30, c 0-30", "b 0/3, c 1/3, a 2/3"),
    // A freed column is reused.
    ("a 0-120, b 0-30, c 60-90", "b 0/2, a 1/2, c 0/2"),
    // A chain of overlaps shares one count: a does not overlap d.
    ("a 0-60, b 30-120, c 60-150, d 90-150", "a 0/3, b 1/3, c 0/3, d 2/3"),
    // A group ends where nothing carries over; the next one counts on its own.
    ("a 0-30, b 10-40, c 40-70", "a 0/2, b 1/2, c 0/1"),
    // Zero-length and very short entries take 15 minutes.
    ("a 0-0, b 5-10, c 20-50", "a 0/2, b 1/2, c 0/1"),
])
internal func packsColumns(schedule: String, expected: String) throws {
    let epoch = Date(timeIntervalSince1970: 0)
    let entries = try schedule.split(separator: ", ").map { item in
        let fields = item.split(separator: " ")
        let minutes = try fields[1].split(separator: "-").map { try #require(Double($0)) }
        let interval = DateInterval(start: epoch + minutes[0] * 60, end: epoch + minutes[1] * 60)
        return TimelineEntry(id: String(fields[0]), title: "", interval: interval)
    }

    for input in [entries, entries.reversed()] {
        let placements = packColumns(input).map { "\($0.entryID) \($0.column)/\($0.columnCount)" }
        #expect(placements.joined(separator: ", ") == expected)
    }
}

@Test
internal func untimedEntriesGetNoPlacement() {
    #expect(packColumns([TimelineEntry(id: "untimed", title: "Untimed")]).isEmpty)
}

@Test
internal func overlappingStressEntriesNeverCoverEachOther() throws {
    let entries = Fixtures.stressEntries(on: Date(timeIntervalSince1970: 0), count: 200)
    let placements = Dictionary(uniqueKeysWithValues: packColumns(entries).map { ($0.entryID, $0) })
    #expect(placements.count == entries.count)

    for (index, entry) in entries.enumerated() {
        let interval = try #require(entry.interval)
        let placement = try #require(placements[entry.id])
        for other in entries.dropFirst(index + 1) {
            let otherInterval = try #require(other.interval)
            if interval.start < otherInterval.end, otherInterval.start < interval.end {
                #expect(placement.column != placements[other.id]?.column)
                #expect(placement.columnCount == placements[other.id]?.columnCount)
            }
        }
    }
}

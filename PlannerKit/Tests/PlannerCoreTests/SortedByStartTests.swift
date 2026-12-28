import Foundation
import PlannerCore
import Testing

@Test
internal func sortsByStartThenEndThenTitle() {
    let epoch = Date(timeIntervalSince1970: 0)
    let late = EventSnapshot(id: "late", title: "A", start: epoch + 7_200, end: epoch + 9_000)
    let earlyLong = EventSnapshot(id: "earlyLong", title: "A", start: epoch, end: epoch + 3_600)
    let earlyShortB = EventSnapshot(id: "earlyShortB", title: "B", start: epoch, end: epoch + 1_800)
    let earlyShortA = EventSnapshot(id: "earlyShortA", title: "A", start: epoch, end: epoch + 1_800)

    let sorted = sortedByStart([late, earlyLong, earlyShortB, earlyShortA])

    #expect(sorted.map(\.id) == ["earlyShortA", "earlyShortB", "earlyLong", "late"])
}

@Test
internal func emptyInputStaysEmpty() {
    #expect(sortedByStart([]).isEmpty)
}

@testable import CalendarStore
import Foundation
import PlannerCore

/// Calendars in memory. The engine is never run against the real store in tests.
internal struct FakeCalendars: MirrorCalendars {
    internal let calendars = ["personal", "work"].map { CalendarInfo(id: $0, name: $0, colorHex: 0) }
    internal var all: [EventSnapshot]
    internal var writes = 0

    internal func events(in window: DateInterval, calendarIDs: [String]) -> [EventSnapshot] {
        all.filter { calendarIDs.contains($0.calendarID) && $0.start < window.end && $0.end >= window.start }
    }

    internal mutating func write(_ pass: MirrorPass, to calendarID: String) {
        writes += 1
        let replaced = Set((pass.deletes + pass.updates.map(\.target)).map(\.id))
        all.removeAll { replaced.contains($0.id) }
        all += (pass.creates + pass.updates.map(\.copy)).map { copy in
            EventSnapshot(
                id: "copy \(writes) of \(copy.marker.line)",
                title: copy.title,
                start: copy.start,
                end: copy.end,
                isAllDay: copy.isAllDay,
                calendarID: calendarID,
                location: copy.location,
                notes: copy.notes
            )
        }
    }
}

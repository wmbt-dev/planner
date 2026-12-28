@testable import CalendarStore
import Foundation
import PlannerCore
import Testing

private let hour = 3_600.0
/// Thursday 24 December 2026, 00:00 UTC.
private let midnightSeconds = 1_798_070_400.0
private let midnight = Date(timeIntervalSince1970: midnightSeconds)

private let rule = MirrorRule(id: "rule", sourceCalendarIDs: ["personal"], targetCalendarID: "work", isEnabled: true)

private func event(_ key: String, in calendarID: String = "personal", at start: Double = 9) -> EventSnapshot {
    EventSnapshot(
        id: "\(key)@\(calendarID)",
        title: key,
        start: midnight + start * hour,
        end: midnight + (start + 1) * hour,
        calendarID: calendarID,
        externalID: key
    )
}

private func run(_ rule: MirrorRule, in store: inout FakeCalendars, writes: Bool) throws -> MirrorPlan {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = .gmt
    return try runMirror(rule, in: &store, writes: writes, today: midnight, calendar: calendar)
}

@Test
internal func dryRunPlansAndWritesNothing() throws {
    var store = FakeCalendars(all: [event("dentist"), event("standup", in: "work")])
    let before = store.all
    var off = rule
    off.isEnabled = false
    let plan = try run(off, in: &store, writes: false)

    #expect(plan.creates.map(\.title) == ["Busy"])
    #expect(store.all == before)
    #expect(store.writes == 0)
}

@Test
internal func runWritesThePlanAndTheNextRunWritesNothing() throws {
    var store = FakeCalendars(all: [event("dentist"), event("lunch", at: 12), event("standup", in: "work")])
    let first = try run(rule, in: &store, writes: true)
    let afterFirst = store.all
    let second = try run(rule, in: &store, writes: true)

    #expect(first.creates.count == 2)
    #expect(afterFirst.count { $0.mirror?.ruleID == "rule" && $0.calendarID == "work" } == 2)
    #expect(second.isEmpty)
    #expect(store.all == afterFirst)
    #expect(store.writes == 1)
}

@Test
internal func sourcesAndOrdinaryEventsOfTheTargetSurviveEveryPass() throws {
    let originals = [event("dentist"), event("lunch", at: 12), event("standup", in: "work")]
    var store = FakeCalendars(all: originals)
    _ = try run(rule, in: &store, writes: true)
    store.all.removeAll { $0.id == originals[0].id }
    let second = try run(rule, in: &store, writes: true)

    #expect(second.deletes.count == 1)
    #expect(store.all.filter { $0.mirror == nil } == Array(originals.dropFirst()))
    #expect(store.all.count { $0.mirror != nil } == 1)
}

@Test
internal func ruleThatIsOffIsNotRun() {
    var store = FakeCalendars(all: [event("dentist")])
    var off = rule
    off.isEnabled = false

    #expect(throws: MirrorRefusal.disabled) {
        try run(off, in: &store, writes: true)
    }
    #expect(store.writes == 0)
}

@Test(arguments: [(MirrorPass.deleteCap, true), (MirrorPass.deleteCap + 1, false)])
internal func passOverTheDeleteCapWritesNothing(gone: Int, isWritten: Bool) throws {
    let doomed = (0..<gone).map { event("gone \($0)", at: Double($0)) }
    var store = FakeCalendars(all: doomed + [event("kept")])
    _ = try run(rule, in: &store, writes: true)
    store.all.removeAll { doomed.contains($0) }
    // A create in the same pass must not be written either.
    store.all.append(event("added", at: 5))
    let before = store.all

    if isWritten {
        #expect(try run(rule, in: &store, writes: true).deletes.count == gone)
        #expect(store.all.count { $0.mirror != nil } == 2)
    } else {
        #expect(throws: MirrorRefusal.tooManyDeletes(gone)) {
            try run(rule, in: &store, writes: true)
        }
        #expect(store.all == before)
        // The dry run still shows what the pass wants.
        #expect(try run(rule, in: &store, writes: false).deletes.count == gone)
    }
}

@Test
internal func passThatReadsNoSourceEventsDeletesNothing() throws {
    var store = FakeCalendars(all: [event("dentist"), event("lunch", at: 12)])
    _ = try run(rule, in: &store, writes: true)
    store.all.removeAll { $0.calendarID == "personal" }
    let plan = try run(rule, in: &store, writes: true)

    #expect(plan.isEmpty)
    #expect(store.all.count == 2)
    #expect(store.writes == 1)
}

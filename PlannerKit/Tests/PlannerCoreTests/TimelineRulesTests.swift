import Foundation
import PlannerCore
import Testing

private let strip = ["birthday", "invoice", "passport"]

@Test(arguments: [
    ("personal", false, strip + ["standup", "dentist-call", "lunch", "parcel", "gym"]),
    ("work", false, ["invoice", "passport", "standup", "design-review", "parcel", "one-on-one"]),
    (
        "work",
        true,
        ["invoice", "passport", "standup", "design-review", "team-social", "parcel", "one-on-one"]
    ),
])
internal func setAndHiddenToggleFilterTheFixtureDay(setID: String, showsHidden: Bool, expected: [String]) throws {
    let set = try #require(Fixtures.sets.first { $0.id == setID })
    let entries = Fixtures.entries(on: Date(timeIntervalSince1970: 0))

    #expect(visibleEntries(entries, in: set, showsHidden: showsHidden).map(\.id) == expected)
}

/// The call runs from minute 0 to minute 30, with a 15-minute lead time.
@Test(arguments: [
    (-16.0, "Zoom", false),
    (-15.0, "Zoom", true),
    (10.0, "Zoom", true),
    (30.0, "Zoom", false),
    (10.0, nil, false),
])
internal func joinIsOfferedFromLeadTimeUntilTheEnd(minute: Double, service: String?, expected: Bool) {
    let start = Date(timeIntervalSince1970: 0)
    let interval = DateInterval(start: start, duration: 1_800)
    let entry = TimelineEntry(id: "call", title: "Call", interval: interval, joinService: service)

    #expect(offersJoin(entry, now: start + minute * 60, leadTime: 900) == expected)
}

@Test
internal func untimedEntryNeverOffersJoin() {
    let entry = TimelineEntry(id: "call", title: "Call", joinService: "Zoom")

    #expect(!offersJoin(entry, now: .now, leadTime: 900))
}

@Test
internal func stressDayIsDeterministicAndStaysInsideTheDay() throws {
    let date = Date(timeIntervalSince1970: 0)
    let entries = Fixtures.stressEntries(on: date, count: 200)
    let day = try #require(Calendar.current.dateInterval(of: .day, for: date))

    #expect(entries == Fixtures.stressEntries(on: date, count: 200))
    #expect(Set(entries.map(\.id)).count == 200)
    #expect(entries.allSatisfy { $0.interval.map { $0.start >= day.start && $0.end <= day.end } ?? false })
    #expect(Fixtures.stressEntries(on: date, count: 0).isEmpty)
}

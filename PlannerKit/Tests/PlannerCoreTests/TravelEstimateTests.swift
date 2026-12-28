import Foundation
import PlannerCore
import Testing

private let minute = 60.0
private let year = 2_026
private let december = 12
private let day = 28
private let hour = 15

/// An event at 15:00 in Berlin on 28 December 2026.
private func eventStart() throws -> Date {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = try #require(TimeZone(identifier: "Europe/Berlin"))
    return try #require(calendar.date(from: DateComponents(year: year, month: december, day: day, hour: hour)))
}

/// The way in seconds and how long before the start it is now, in minutes.
@Test(arguments: [
    (1_500.0, TravelMode.car, 120.0, "en_GB", "25 min by car · leave by 14:35 · arrive 15:00"),
    (1_441.0, TravelMode.car, 120.0, "en_GB", "25 min by car · leave by 14:35 · arrive 15:00"),
    (3_900.0, TravelMode.transit, 120.0, "en_GB", "1 hr, 5 min by transit · leave by 13:55 · arrive 15:00"),
    (600.0, TravelMode.walk, 120.0, "en_US", "10 min on foot · leave by 2:50\u{202F}PM · arrive 3:00\u{202F}PM"),
    (600.0, TravelMode.cycle, 120.0, "de_DE", "10 Min. by bike · leave by 14:50 · arrive 15:00"),
    (1_500.0, TravelMode.car, 25.0, "en_GB", "25 min by car · leave now · arrive 15:00"),
    (1_500.0, TravelMode.car, 10.0, "en_GB", "25 min by car · leave now · arrive 15:15"),
    (30.0, TravelMode.walk, 120.0, "en_GB", "1 min on foot · leave by 14:59 · arrive 15:00"),
])
internal func travelLine(
    seconds: Double,
    mode: TravelMode,
    minutesBefore: Double,
    locale: String,
    expected: String
) throws {
    let begins = try eventStart()

    let line = TravelEstimate(seconds: seconds, mode: mode).line(
        arriving: begins,
        now: begins.addingTimeInterval(-minutesBefore * minute),
        locale: Locale(identifier: locale),
        timeZone: try #require(TimeZone(identifier: "Europe/Berlin"))
    )

    #expect(line == expected)
}

/// Minutes from now to the start; negative once it has begun.
@Test(arguments: [(60.0, false, true), (0.0, false, false), (-10.0, false, false), (60.0, true, false)])
internal func travelIsForTimedEventsAhead(minutesAhead: Double, isAllDay: Bool, expected: Bool) throws {
    let begins = try eventStart()
    let now = begins.addingTimeInterval(-minutesAhead * minute)

    #expect(TravelEstimate.isShown(start: begins, isAllDay: isAllDay, now: now) == expected)
}

@Test
internal func travelPlanIsKeptPerEntryAndAnEmptyOneIsDropped() {
    let plan = TravelPlan(start: .saved("Office"), early: 15)
    let saved = TravelPlan.data([:], setting: plan, for: "a")

    #expect(TravelPlan.all(in: saved) == ["a": plan])
    #expect(TravelPlan.all(in: TravelPlan.data(TravelPlan.all(in: saved), setting: TravelPlan(), for: "a")).isEmpty)
    #expect(TravelPlan.all(in: Data()).isEmpty)
}

@Test
internal func arrivingEarlyMovesTheArrival() {
    let start = Date(timeIntervalSince1970: 3_600)

    #expect(TravelEstimate.arrival(start: start, minutesEarly: 15) == Date(timeIntervalSince1970: 2_700))
    #expect(TravelEstimate.arrival(start: start, minutesEarly: 0) == start)
}

/// A tram that leaves 12 minutes before the latest moment is the time to leave; one that leaves too late is not.
@Test(arguments: [
    (-12.0, "25 min by transit · leave by 14:23 · arrive 14:48"),
    (5.0, "25 min by transit · leave by 14:35 · arrive 15:00"),
])
internal func travelLineLeavesWhenTheMapSays(minutesFromLatest: Double, expected: String) throws {
    let begins = try eventStart()
    let departure = begins.addingTimeInterval((minutesFromLatest - 25) * minute)

    let line = TravelEstimate(seconds: 1_500, mode: .transit, departure: departure).line(
        arriving: begins,
        now: begins.addingTimeInterval(-120 * minute),
        locale: Locale(identifier: "en_GB"),
        timeZone: try #require(TimeZone(identifier: "Europe/Berlin"))
    )

    #expect(line == expected)
}

@Test
internal func travelPlanOfAnEntryWithoutAnEventIsKeptByItsOwnId() {
    #expect(TravelPlan.id(of: TimelineEntry(id: "abc", title: "Lunch")) == "abc")
}

@Test
internal func theWayStartsWhereTheSettingsSayIfThatPlaceIsStillThere() {
    let places = [SavedPlace(name: "Home", address: "1 Main St"), SavedPlace(name: "Office", address: "2 Side St")]

    #expect(TravelPlan.defaultStart(stored: "Office", places: places) == .saved("Office"))
    #expect(TravelPlan.defaultStart(stored: "Gone", places: places) == .saved("Home"))
    #expect(TravelPlan.defaultStart(stored: nil, places: places) == .saved("Home"))
    #expect(TravelPlan.defaultStart(stored: SavedPlace.currentLocation, places: places) == .current)
    #expect(TravelPlan.defaultStart(stored: "Home", places: [SavedPlace(name: "Home", address: "")]) == .current)
}

@Test
internal func thePreviousEventIsTheOneWithAPlaceThatEndsLastBefore() throws {
    let begins = try eventStart()
    func event(_ id: String, endsMinutesBefore: Double, location: String?) -> TimelineEntry {
        let end = begins.addingTimeInterval(-endsMinutesBefore * minute)
        let interval = DateInterval(start: end - minute, end: end)
        return TimelineEntry(id: id, title: id, interval: interval, location: location)
    }
    let entries = [
        event("early", endsMinutesBefore: 180, location: "Office"),
        event("lunch", endsMinutesBefore: 60, location: "Café Lumen"),
        event("call", endsMinutesBefore: 10, location: "https://zoom.us/j/1"),
        event("nowhere", endsMinutesBefore: 5, location: nil),
        event("after", endsMinutesBefore: -30, location: "Gym"),
    ]

    #expect(TravelPlan.previousLocation(before: begins, among: entries, not: "x") == "Café Lumen")
    #expect(TravelPlan.previousLocation(before: begins, among: entries, not: "lunch") == "Office")
    #expect(TravelPlan.previousLocation(before: begins, among: [], not: "x") == nil)
}

@Test
internal func aPlanThatOnlyTurnsTravelOffIsKept() {
    var plan = TravelPlan()
    plan.isOff = true

    #expect(TravelPlan.all(in: TravelPlan.data([:], setting: plan, for: "a"))["a"]?.isOff == true)
    #expect(TravelPlan.all(in: Data(#"{"a":{"early":5}}"#.utf8))["a"] == TravelPlan(early: 5))
}

/// Moving an event keeps its plan; each occurrence of a series has its own.
@Test
internal func travelPlanFollowsAnEventThatIsMoved() throws {
    let begins = try eventStart()
    func stableID(start: Date, isOfSeries: Bool) -> String? {
        EventSnapshot(
            id: "x",
            title: "Dinner",
            start: start,
            end: start + minute,
            externalID: "ext",
            isOfSeries: isOfSeries
        )
        .stableID
    }

    #expect(stableID(start: begins, isOfSeries: false) == stableID(start: begins + minute, isOfSeries: false))
    #expect(stableID(start: begins, isOfSeries: true) != stableID(start: begins + minute, isOfSeries: true))
    #expect(EventSnapshot(id: "x", title: "Dinner", start: begins, end: begins).stableID == nil)
}

/// The time to leave, the top of the event and the end of the entry above, in points; the least height is 18.
@Test(arguments: [
    (500.0, 600.0, 0.0, 500.0),
    (585.6, 600.0, 0.0, 582.0),
    (585.6, 600.0, 570.0, 582.0),
    (585.6, 600.0, 582.0, 582.0),
    (500.0, 600.0, 560.0, 560.0),
    (-20.0, 60.0, 0.0, 0.0),
])
internal func cardStartsAtTheTimeToLeaveOrTheLeastHeightAbove(
    leave: Double,
    event: Double,
    ceiling: Double,
    expected: Double
) {
    #expect(TravelEstimate.cardTop(leave: leave, event: event, ceiling: ceiling, shortest: 18) == expected)
}

@Test(arguments: [(585.6, 600.0, 590.0), (500.0, 600.0, 583.0), (585.6, 600.0, 600.0), (5.0, 10.0, 0.0)])
internal func noCardWhereTheEntryAboveLeavesTooLittleRoom(leave: Double, event: Double, ceiling: Double) {
    #expect(TravelEstimate.cardTop(leave: leave, event: event, ceiling: ceiling, shortest: 18) == nil)
}

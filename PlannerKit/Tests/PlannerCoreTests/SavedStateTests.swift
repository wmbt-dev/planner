import Foundation
import PlannerCore
import Testing

private let hour = 3_600.0
private let dayLength = 86_400.0
/// Thursday 24 December 2026, 00:00 UTC.
private let midnightSeconds = 1_798_070_400.0
private let midnight = Date(timeIntervalSince1970: midnightSeconds)

private func calendar(_ zone: String = "UTC") throws -> Calendar {
    var gregorian = Calendar(identifier: .gregorian)
    gregorian.timeZone = try #require(TimeZone(identifier: zone))
    return gregorian
}

private func event(
    _ externalID: String?,
    _ title: String = "Sync",
    from start: Double = 9,
    to end: Double = 10,
    in calendarID: String = "work",
    occurrence: Double? = nil
) -> EventSnapshot {
    EventSnapshot(
        id: UUID().uuidString,
        title: title,
        start: midnight + start * hour,
        end: midnight + end * hour,
        calendarID: calendarID,
        externalID: externalID,
        occurrence: occurrence.map { midnight + $0 * hour }
    )
}

private func entries(_ events: [EventSnapshot]) throws -> [TimelineEntry] {
    let day = DateInterval(start: midnight, duration: dayLength)
    return dayEntries(events: events, reminders: [], on: day, today: midnight, calendar: try calendar())
}

/// The state as the next launch reads it.
private func relaunched(_ state: SavedState) throws -> SavedState {
    try JSONDecoder().decode(SavedState.self, from: JSONEncoder().encode(state))
}

/// "Sync", 9 to 10, with the external identifier "a", is hidden; then the calendar has `event`.
@Test(arguments: [
    (event("a"), true),
    // Renamed, or this occurrence moved: the identifier and the occurrence still match.
    (event("a", "Review"), true),
    (event("a", from: 11, to: 12, occurrence: 9), true),
    // New identifier, or none: the fingerprint matches.
    (event("b", " SYNC "), true),
    (event(nil), true),
    // Another occurrence of the series.
    (event("a", from: 11, to: 12), false),
    // Another event.
    (event("b", "Review"), false),
    (event("b", to: 11), false),
    (event(nil, "Review"), false),
])
internal func hiddenEventIsFoundAgain(event later: EventSnapshot, isHidden: Bool) throws {
    var state = SavedState()
    state.setHidden(true, for: try #require(try entries([event("a")]).first))

    let marked = try relaunched(state).markingHidden(entries([later]))

    #expect(marked.map(\.isHidden) == [isHidden])
}

@Test
internal func eventsWithoutAnIdentifierDoNotMatchEachOther() throws {
    var state = SavedState()
    state.setHidden(true, for: try #require(try entries([event(nil)]).first))

    #expect(state.markingHidden(try entries([event(nil, "Review")])).map(\.isHidden) == [false])
}

@Test
internal func hidingAMergedEntryHidesEveryCopy() throws {
    let copies = [event("a"), event("b", in: "personal")]
    let merged = try #require(try entries(copies).first)
    var state = SavedState()
    state.setHidden(true, for: merged)

    for shown in [copies, [copies[0]], [copies[1]]] {
        #expect(state.markingHidden(try entries(shown)).map(\.isHidden) == [true])
    }

    state.setHidden(false, for: merged)
    #expect(state == SavedState())
}

@Test
internal func mergedEntryWithAnEventThatIsNotHiddenShows() throws {
    var state = SavedState()
    state.setHidden(true, for: try #require(try entries([event("a", "Old title")]).first))

    let merged = state.markingHidden(try entries([event("a"), event("b", in: "personal")]))

    #expect(merged.map(\.isHidden) == [false])
}

/// An all-day event has no time zone: on a trip it starts at another moment, but on the same day.
@Test
internal func hiddenAllDayEventStaysHiddenInAnotherTimeZone() throws {
    let keys = try ["UTC", "Asia/Tokyo", "America/Los_Angeles"].map { zone in
        let local = try calendar(zone)
        let start = try #require(local.date(from: DateComponents(year: 2_026, month: 12, day: 24)))
        let holiday = EventSnapshot(id: zone, title: "Holiday", start: start, end: start + 23 * hour, isAllDay: true)
        return HideKey(holiday, calendar: local)
    }

    #expect(Set(keys).count == 1)
}

@Test
internal func remindersAreNotSavedAsHidden() {
    let reminder = TimelineEntry(id: "reminder", title: "Parcel", kind: .reminder)
    var state = SavedState()
    state.setHidden(true, for: reminder)

    #expect(state == SavedState())
    #expect(state.markingHidden([reminder]) == [reminder])
}

@Test
internal func setsSurviveARelaunchEvenWhenACalendarIsGone() throws {
    var work = CalendarSet(id: "1", name: "Work", symbolName: "briefcase", code: "", calendarIDs: ["work", "gone"])
    // Where new entries go while the set is shown.
    work.newEventCalendarID = "work"
    work.newReminderListID = "inbox"
    var state = SavedState()
    state.save(work)
    state.activeSetID = work.id

    let restored = try relaunched(state)

    let sets = restored.allSets(calendars: [CalendarInfo(id: "work", name: "Work", colorHex: 0)])
    #expect(sets.map(\.id) == [CalendarSet.everythingID, "1"])
    #expect(sets.first?.calendarIDs == ["work"])
    #expect(sets.last == work)
    #expect(restored.activeSetID == "1")
}

@Test
internal func setsAreReplacedAndDeleted() {
    var set = CalendarSet(id: "1", name: "Work", symbolName: nil, code: "", calendarIDs: ["work"])
    var state = SavedState()
    state.save(set)
    state.activeSetID = set.id
    set.name = "Office"
    state.save(set)
    #expect(state.sets == [set])

    state.deleteSet(CalendarSet.everythingID)
    #expect(state.sets == [set])

    state.deleteSet(set.id)
    #expect(state == SavedState())
}

/// What the app saved before mirroring existed: the sets and the picked set must survive the update.
@Test
internal func stateSavedBeforeMirroringReadsWithNoRules() throws {
    let old = """
        {"sets":[{"id":"1","name":"Work","symbolName":"briefcase","code":"","calendarIDs":["work"]}],\
        "activeSetID":"1","hidden":[]}
        """

    let state = try JSONDecoder().decode(SavedState.self, from: Data(old.utf8))

    #expect(state.mirrorRules.isEmpty)
    #expect(state.sets.map(\.name) == ["Work"])
    #expect(state.activeSetID == "1")
}

@Test
internal func hiddenAndMutedEventsReachAnotherDeviceAndItsOwnSetsStay() throws {
    let entry = try #require(try entries([event("a")]).first)
    var mac = SavedState()
    mac.setHidden(true, for: entry)
    mac.mutes.mute(entry, wholeSeries: true)
    mac.mutes.calendarIDs = ["mac-only"]

    var phone = SavedState()
    phone.save(CalendarSet(id: "1", name: "Work", symbolName: nil, code: "", calendarIDs: ["work"]))
    phone.synced = try #require(SyncedMarks(data: mac.synced.encoded()))

    let marked = try #require(phone.marking([entry]).first)
    #expect(marked.isHidden)
    #expect(marked.isMuted)
    #expect(phone.sets.count == 1)
    // A calendar has another identifier on each device.
    #expect(phone.mutes.calendarIDs.isEmpty)
    #expect(SyncedMarks(data: nil) == nil)
}

@Test
internal func emptySavedStateReadsAsAFirstLaunch() throws {
    #expect(try JSONDecoder().decode(SavedState.self, from: Data("{}".utf8)) == SavedState())
}

@Test
internal func mirrorRulesSurviveARelaunchAndAreReplacedAndDeleted() throws {
    var rule = MirrorRule(
        id: "1",
        name: "Block work",
        sourceCalendarIDs: ["personal"],
        targetCalendarID: "work",
        fields: [.title, .location]
    )
    var state = SavedState()
    state.save(rule)
    state.save(MirrorRule(id: "2", name: "Other"))
    #expect(try relaunched(state) == state)

    rule.isEnabled = true
    state.save(rule)
    #expect(try relaunched(state).mirrorRules.map(\.isEnabled) == [true, false])

    state.deleteMirrorRule("2")
    #expect(state.mirrorRules == [rule])
    state.deleteMirrorRule(rule.id)
    #expect(state == SavedState())
}

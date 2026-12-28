import Foundation
import PlannerCore
import Testing

private let hour = 3_600.0
private let dayLength = 86_400.0
private let noon = 43_200.0
/// Thursday 24 December 2026, 00:00 UTC.
private let midnightSeconds = 1_798_070_400.0
private let midnight = Date(timeIntervalSince1970: midnightSeconds)
private let utc: Calendar = {
    var gregorian = Calendar(identifier: .gregorian)
    gregorian.timeZone = .gmt
    return gregorian
}()

private func event(_ externalID: String?, at start: Double = 9, in calendarID: String = "work") -> EventSnapshot {
    EventSnapshot(
        id: UUID().uuidString,
        title: "Sync",
        start: midnight + start * hour,
        end: midnight + (start + 1) * hour,
        calendarID: calendarID,
        externalID: externalID,
        isRepeating: true
    )
}

private func entries(_ events: [EventSnapshot], _ reminders: [ReminderSnapshot] = []) -> [TimelineEntry] {
    let day = DateInterval(start: midnight, duration: dayLength)
    return dayEntries(events: events, reminders: reminders, on: day, today: midnight, calendar: utc)
}

/// A reminder due at noon, `daysLater` days after 24 December.
private func reminder(_ id: String, daysLater: Double = 0, in listID: String = "inbox") -> ReminderSnapshot {
    ReminderSnapshot(
        id: id,
        title: "Parcel",
        due: utc.dateComponents(
            [.year, .month, .day, .hour],
            from: midnight + daysLater * dayLength + noon
        ),
        calendarID: listID
    )
}

/// The state as the next launch reads it.
private func relaunched(_ state: SavedState) throws -> SavedState {
    try JSONDecoder().decode(SavedState.self, from: JSONEncoder().encode(state))
}

/// "Sync" at 9 with the external identifier "a" is muted, alone or as a series; then the calendar has `event`.
@Test(arguments: [
    (false, event("a"), true),
    // Another occurrence of the series.
    (false, event("a", at: 11), false),
    (true, event("a", at: 11), true),
    // Another event.
    (true, event("b", at: 11), false),
    // An event the account has not named yet is muted alone, whatever was asked.
    (true, event(nil), true),
])
internal func mutedEventIsFoundAgain(wholeSeries: Bool, event later: EventSnapshot, isMuted: Bool) throws {
    var state = SavedState()
    let first = try #require(entries([event(later.externalID == nil ? nil : "a")]).first)
    state.mutes.mute(first, wholeSeries: wholeSeries)

    let marked = try relaunched(state).marking(entries([later]))

    #expect(marked.map(\.isMuted) == [isMuted])
    #expect(marked.map(\.isRepeating) == [true])
    #expect(try relaunched(state).mutes.covers(later, calendar: utc) == isMuted)
}

@Test
internal func mutingAndUnmutingAMergedEntryCoversEveryCopy() throws {
    let copies = [event("a"), event("b", in: "personal")]
    let merged = try #require(entries(copies).first)
    for wholeSeries in [false, true] {
        var state = SavedState()
        state.mutes.mute(merged, wholeSeries: wholeSeries)

        for shown in [copies, [copies[0]], [copies[1]]] {
            #expect(state.marking(entries(shown)).map(\.isMuted) == [true])
        }

        state.mutes.unmute(merged)
        #expect(state == SavedState())
    }
}

/// A repeating reminder is one reminder: the mute holds on whatever day it is due.
@Test
internal func mutedReminderStaysMutedOnItsNextDueDay() throws {
    var state = SavedState()
    state.mutes.mute(try #require(entries([], [reminder("r")]).first))
    let later = DateInterval(start: midnight + dayLength, duration: dayLength)
    let next = dayEntries(
        events: [],
        reminders: [reminder("r", daysLater: 1), reminder("s", daysLater: 1)],
        on: later,
        today: midnight,
        calendar: utc
    )

    #expect(try relaunched(state).marking(next).map(\.isMuted) == [true, false])
    #expect(state.mutes.covers(reminder("r", daysLater: 1)))
    #expect(!state.mutes.covers(reminder("s")))
}

@Test
internal func mutedCalendarMutesItsEntriesUntilItIsUnmuted() throws {
    var state = SavedState()
    state.mutes.calendarIDs = ["work", "inbox"]
    let shown = entries([event("a"), event("b", at: 11, in: "personal")], [reminder("r")])

    #expect(try relaunched(state).marking(shown).map(\.isMuted) == [true, false, true])
    let first = try #require(shown.first)
    #expect(state.mutes.coversCalendars(of: first))
    // Unmuting the entry does not lift the mute of its calendar.
    state.mutes.unmute(first)
    #expect(state.mutes.covers(first))

    state.mutes.calendarIDs = []
    #expect(state == SavedState())
}

/// A copy in a calendar that is not muted still notifies, so the merged entry is not marked.
@Test
internal func mergedEntryWithOneMutedCalendarIsNotMuted() {
    var state = SavedState()
    state.mutes.calendarIDs = ["work"]

    #expect(state.marking(entries([event("a"), event("b", in: "personal")])).map(\.isMuted) == [false])
}

/// What the app saved before mutes existed: the hidden events and the sets must survive the update.
@Test
internal func stateSavedBeforeMutesReadsWithNothingMuted() throws {
    let old = """
        {"sets":[{"id":"1","name":"Work","symbolName":"briefcase","code":"","calendarIDs":["work"]}],\
        "activeSetID":"1","hidden":[],"mirrorRules":[]}
        """

    let state = try JSONDecoder().decode(SavedState.self, from: Data(old.utf8))

    #expect(state.mutes == Mutes())
    #expect(state.sets.map(\.name) == ["Work"])
}

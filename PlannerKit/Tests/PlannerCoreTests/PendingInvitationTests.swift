import Foundation
import PlannerCore
import Testing

private let hour = 3_600.0
/// Thursday 24 December 2026, 00:00 UTC; every time below counts hours from it.
private let midnightSeconds = 1_798_070_400.0
private let midnight = Date(timeIntervalSince1970: midnightSeconds)

private func utcCalendar() throws -> Calendar {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = try #require(TimeZone(identifier: "UTC"))
    return calendar
}

private func event(
    _ id: String,
    at start: Double,
    needsAnswer: Bool = true,
    calendarID: String = "work",
    externalID: String? = nil
) -> EventSnapshot {
    EventSnapshot(
        id: id,
        title: "Review",
        start: midnight + start * hour,
        end: midnight + (start + 1) * hour,
        calendarID: calendarID,
        externalID: externalID,
        needsAnswer: needsAnswer
    )
}

private func pendingIDs(_ events: [EventSnapshot], atHour now: Double = 0) throws -> [String] {
    pendingInvitations(among: events, now: midnight + now * hour, calendar: try utcCalendar()).map(\.id)
}

@Test
internal func unansweredInvitationIsMarkedOnTheTimeline() throws {
    let day = DateInterval(start: midnight, duration: 24 * hour)
    let events = [event("invited", at: 9), event("own", at: 11, needsAnswer: false)]

    let entries = dayEntries(events: events, reminders: [], on: day, today: midnight, calendar: try utcCalendar())

    #expect(entries.map(\.needsAnswer) == [true, false])
}

@Test
internal func mergedDuplicateNamesTheCalendarOfItsInvitation() throws {
    let day = DateInterval(start: midnight, duration: 24 * hour)
    let events = [event("own", at: 9, needsAnswer: false, calendarID: "home"), event("invited", at: 9)]

    let entries = dayEntries(events: events, reminders: [], on: day, today: midnight, calendar: try utcCalendar())

    #expect(entries.map(\.answerCalendarID) == ["work"])
}

@Test
internal func pendingInvitationsAreTheUnansweredOnesSoonestFirst() throws {
    let events = [event("later", at: 30), event("answered", at: 10, needsAnswer: false), event("sooner", at: 9)]

    #expect(try pendingIDs(events) == ["sooner", "later"])
}

@Test(arguments: [
    // Still running counts; over does not.
    (9.5, ["meeting"]),
    (10.0, []),
])
internal func invitationThatHasEndedIsNotListed(now: Double, listed: [String]) throws {
    #expect(try pendingIDs([event("meeting", at: 9)], atHour: now) == listed)
}

@Test
internal func repeatingInvitationIsListedOnceByItsNextOccurrence() throws {
    let events = [
        event("weekly@2", at: 33, externalID: "series"),
        event("weekly@1", at: 9, externalID: "series"),
        event("other", at: 10, externalID: "other"),
    ]

    #expect(try pendingIDs(events) == ["weekly@1", "other"])
}

@Test
internal func invitationCopiedToTwoCalendarsIsListedOnceAsTheMergedEntry() throws {
    let events = [
        event("copy-b", at: 9, calendarID: "b", externalID: "shared"),
        event("copy-a", at: 9, needsAnswer: false, calendarID: "a", externalID: "shared"),
    ]

    let found = pendingInvitations(among: events, now: midnight, calendar: try utcCalendar())

    #expect(found.map(\.entry.calendarIDs.count) == [2])
    #expect(found.map(\.entry.needsAnswer) == [true])
    #expect(found.map(\.start) == [midnight + 9 * hour])
}

@Test
internal func calendarLinkNamesTheItemAndForASeriesTheOccurrence() {
    #expect(
        calendarAppURL(itemID: "ABC-1", occurrence: nil)?.absoluteString
            == "ical://ekevent/ABC-1?method=show&options=more"
    )
    #expect(
        calendarAppURL(itemID: "ABC-1", occurrence: midnight + 9 * hour)?.absoluteString
            == "ical://ekevent/20261224T090000Z/ABC-1?method=show&options=more"
    )
}

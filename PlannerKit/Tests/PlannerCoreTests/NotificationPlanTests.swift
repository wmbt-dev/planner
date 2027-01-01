import Foundation
import PlannerCore
import Testing

private let minute = 60.0
private let hour = 3_600.0
private let dayLength = 86_400.0
private let lead = 900.0
/// Thursday 24 December 2026, 00:00 UTC.
private let midnightSeconds = 1_798_070_400.0
private let midnight = Date(timeIntervalSince1970: midnightSeconds)
private let nowHour = 8.0
/// 08:00 that day.
private let now = midnight + nowHour * hour
/// The next occurrence of the series: 10:00 the day after.
private let nextStart = 34.0
private let otherStart = 11.0
private let shoppingHour = 13.0
private let utc: Calendar = {
    var gregorian = Calendar(identifier: .gregorian)
    gregorian.timeZone = .gmt
    return gregorian
}()

private func event(
    _ id: String,
    at start: Double = 10,
    in calendarID: String = "work",
    externalID: String? = nil,
    isAllDay: Bool = false
) -> EventSnapshot {
    EventSnapshot(
        id: id,
        title: "Sync",
        start: midnight + start * hour,
        end: midnight + (start + 1) * hour,
        isAllDay: isAllDay,
        calendarID: calendarID,
        externalID: externalID ?? id
    )
}

/// A reminder due on 24 December at `start` hours, or with `nil` on the day at no time.
private func reminder(
    _ id: String,
    at start: Double? = 12,
    in listID: String = "inbox",
    isCompleted: Bool = false
) -> ReminderSnapshot {
    ReminderSnapshot(
        id: id,
        title: "Parcel",
        due: utc.dateComponents(
            start == nil ? [.year, .month, .day] : [.year, .month, .day, .hour, .minute],
            from: midnight + (start ?? 0) * hour
        ),
        calendarID: listID,
        isCompleted: isCompleted
    )
}

private func entries(_ events: [EventSnapshot], _ reminders: [ReminderSnapshot] = []) -> [TimelineEntry] {
    let day = DateInterval(start: midnight, duration: dayLength)
    return dayEntries(events: events, reminders: reminders, on: day, today: midnight, calendar: utc)
}

/// When the plan fires, in hours after midnight.
private func fires(_ sources: NotificationSources, _ state: SavedState = SavedState(), limit: Int = 64) -> [Double] {
    NotificationPlan.make(from: sources, state: state, lead: lead, now: now, calendar: utc, limit: limit)
        .map { $0.fire.timeIntervalSince(midnight) / hour }
}

/// An event at 10:00 with `alerts`; it is 08:00.
@Test(arguments: [
    // No alerts of its own: the default lead time from Settings.
    ([], [9.75]),
    // Its own alerts, the nearest first; the default is not added.
    ([.before(30 * minute), .before(hour)], [9, 9.5]),
    ([.before(0)], [10]),
    // After the start, and at a moment of its own.
    ([.before(-30 * minute)], [10.5]),
    ([.onDate(midnight + 9 * hour)], [9]),
    // The same moment twice notifies once.
    ([.before(hour), .onDate(midnight + 9 * hour)], [9]),
    // Already past: 07:00, and exactly now.
    ([.before(3 * hour), .before(2 * hour), .before(hour)], [9]),
] as [([EntryAlert], [Double])])
internal func eventIsNotifiedAtItsAlerts(alerts: [EntryAlert], expected: [Double]) {
    #expect(fires(NotificationSources(events: [event("a")], alerts: ["a": alerts])) == expected)
}

/// An all-day event with `alerts`; it is 08:00 on its day.
@Test(arguments: [
    // At its own alert, 09:00 on the day.
    ([.before(-9 * hour)], [9]),
    // Never at the default lead time: that would be late on the evening before.
    ([], []),
] as [([EntryAlert], [Double])])
internal func allDayEventIsNotifiedOnlyAtItsOwnAlerts(alerts: [EntryAlert], expected: [Double]) {
    let sources = NotificationSources(events: [event("a", at: 0, isAllDay: true)], alerts: ["a": alerts])

    #expect(fires(sources) == expected)
}

/// A reminder due on 24 December; it is 08:00.
@Test(arguments: [
    (reminder("r"), [12.0]),
    // Due on the day, at no time.
    (reminder("r", at: nil), []),
    // Overdue, and ticked.
    (reminder("r", at: 7), []),
    (reminder("r", isCompleted: true), []),
] as [(ReminderSnapshot, [Double])])
internal func reminderIsNotifiedWhenDue(reminder: ReminderSnapshot, expected: [Double]) {
    #expect(fires(NotificationSources(reminders: [reminder])) == expected)
}

@Test
internal func notificationOpensTheDayOfItsEntry() throws {
    let planned = NotificationPlan.make(
        from: NotificationSources(events: [event("a", at: 30)], reminders: [reminder("r")]),
        state: SavedState(),
        lead: lead,
        now: now,
        calendar: utc
    )

    #expect(planned.map(\.title) == ["Parcel", "Sync"])
    #expect(planned.map(\.link?.absoluteString) == ["planner://day/2026-12-24", "planner://day/2026-12-25"])
    let link = try #require(planned.last?.link)
    #expect(DayLink.day(from: link, calendar: utc) == midnight + dayLength)
    // The same alert keeps its identifier, so a refresh replaces it.
    #expect(planned.first?.id == "r|\(midnight.timeIntervalSince1970 + 12 * hour)")
}

@Test
internal func copiesOfOneEventNotifyOnceWithTheAlertsOfBoth() {
    let sources = NotificationSources(
        events: [event("a"), event("b", in: "personal")],
        alerts: ["b": [.before(hour)]]
    )

    #expect(fires(sources) == [9])
}

/// The system keeps 64: the nearest are the ones worth keeping.
@Test
internal func onlyTheNearestFitTheSystemLimit() {
    let count = 70
    let events = (0..<count).reversed().map { event("\($0)", at: 10 + Double($0)) }

    let planned = fires(NotificationSources(events: events))

    #expect(planned.count == NotificationPlan.pendingLimit)
    #expect(planned.first == 9.75)
    #expect(planned == planned.sorted())
    #expect(fires(NotificationSources(events: events), limit: 2) == [9.75, 10.75])
}

/// Events "a" at 10:00 and at 34:00 (the next occurrence), "b" in another calendar, and two reminders.
private let everything = NotificationSources(
    events: [
        event("a1", externalID: "a"),
        event("a2", at: nextStart, externalID: "a"),
        event("b", at: otherStart, in: "personal"),
    ],
    reminders: [reminder("r"), reminder("s", at: shoppingHour, in: "shopping")]
)

private func muted(_ change: (inout Mutes) -> Void) -> SavedState {
    var state = SavedState()
    change(&state.mutes)
    return state
}

@Test
internal func mutesLeaveNotificationsOut() throws {
    let shown = entries(everything.events, everything.reminders)
    let first = try #require(shown.first { $0.id == "a1" })
    let parcel = try #require(shown.first { $0.kind == .reminder })
    let all = [9.75, 10.75, 12, 13, 33.75]
    #expect(fires(everything) == all)

    // This event, the whole series, a reminder, a list and a calendar.
    #expect(fires(everything, muted { $0.mute(first) }) == [10.75, 12, 13, 33.75])
    #expect(fires(everything, muted { $0.mute(first, wholeSeries: true) }) == [10.75, 12, 13])
    #expect(fires(everything, muted { $0.mute(parcel) }) == [9.75, 10.75, 13, 33.75])
    #expect(fires(everything, muted { $0.calendarIDs = ["shopping"] }) == [9.75, 10.75, 12, 33.75])
    #expect(fires(everything, muted { $0.calendarIDs = ["work"] }) == [10.75, 12, 13])
    // Unmuting lifts the mute of the series too.
    #expect(fires(everything, muted { $0.mute(first, wholeSeries: true); $0.unmute(first) }) == all)
}

@Test
internal func aCopyInAnotherCalendarStillNotifiesWhenOneCalendarIsMuted() {
    let copies = NotificationSources(events: [event("a"), event("b", in: "personal")])

    #expect(fires(copies, muted { $0.calendarIDs = ["work"] }) == [9.75])
    #expect(fires(copies, muted { $0.calendarIDs = ["work", "personal"] }).isEmpty)
}

@Test
internal func hiddenEventsDoNotNotify() throws {
    var state = SavedState()
    state.setHidden(true, for: try #require(entries(everything.events).first { $0.id == "b" }))

    #expect(fires(everything, state) == [9.75, 12, 13, 33.75])
}

@Test
internal func theHorizonHoldsTheDaysThatFillTheLimitAtOneNotificationADay() {
    let dayHours = 24.0
    // An event at 10:00 on each of a hundred days.
    let daily = NotificationSources(events: (0..<100).map { event("d\($0)", at: 10 + dayHours * Double($0)) })
    let planned = fires(daily)

    #expect(planned.count == NotificationPlan.pendingLimit)
    // The last one planned is within the days that are read: a longer horizon would add nothing.
    #expect(planned.last.map { $0 < nowHour + dayHours * Double(NotificationPlan.horizonDays) } == true)
}

import Foundation
import PlannerCore
import Testing

private let hour = 3_600.0
private let dayLength = 86_400.0
/// Thursday 24 December 2026, 00:00 UTC.
private let midnightSeconds = 1_798_070_400.0
private let midnight = Date(timeIntervalSince1970: midnightSeconds)
private let calendars = ["work", "home"].map { CalendarInfo(id: $0, name: $0, colorHex: 0) }

private func gregorian(_ zone: String) throws -> Calendar {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = try #require(TimeZone(identifier: zone))
    return calendar
}

private func entries() throws -> [TimelineEntry] {
    let events = ["work", "home"].map { calendarID in
        EventSnapshot(
            id: calendarID,
            title: calendarID,
            start: midnight + hour,
            end: midnight + hour + hour,
            calendarID: calendarID,
            externalID: calendarID
        )
    }
    let day = DateInterval(start: midnight, duration: dayLength)
    return dayEntries(events: events, reminders: [], on: day, today: midnight, calendar: try gregorian("UTC"))
}

@Test
internal func widgetShowsEverythingOnFirstLaunch() throws {
    let shown = WidgetShare.visible(try entries(), calendars: calendars, state: SavedState())

    #expect(Set(shown.flatMap(\.calendarIDs)) == ["home", "work"])
}

@Test
internal func widgetKeepsToThePickedSet() throws {
    var state = SavedState()
    state.save(CalendarSet(id: "w", name: "Work", symbolName: nil, code: "WRK", calendarIDs: ["work"]))
    state.activeSetID = "w"

    let shown = WidgetShare.visible(try entries(), calendars: calendars, state: state)

    #expect(shown.map(\.calendarIDs) == [["work"]])
}

@Test
internal func widgetFallsBackWhenThePickedSetIsGone() throws {
    var state = SavedState()
    state.activeSetID = "gone"

    #expect(WidgetShare.visible(try entries(), calendars: calendars, state: state).count == 2)
}

@Test
internal func widgetLeavesOutHiddenEntries() throws {
    var state = SavedState()
    let all = try entries()
    state.setHidden(true, for: try #require(all.first { $0.calendarIDs == ["home"] }))

    #expect(WidgetShare.visible(all, calendars: calendars, state: state).map(\.calendarIDs) == [["work"]])
}

@Test
internal func widgetLeavesOutPartsTurnedOff() throws {
    let all = try entries()

    #expect(WidgetShare.visible(all, calendars: calendars, state: SavedState(), hiding: [.events]).isEmpty)
    #expect(WidgetShare.visible(all, calendars: calendars, state: SavedState(), hiding: [.reminders]).count == 2)
    #expect(WidgetPart.of(TimelineEntry(id: "todo", title: "todo", kind: .reminder)) == .allDayReminders)
    #expect(WidgetPart.of(TimelineEntry(id: "birthday", title: "birthday", isAllDay: true)) == .allDayEvents)
}

/// A reminder the widget ticked and reads back, since it is on no day any more, keeps to the widget's rules.
@Test
internal func widgetRulesHoldForATickedReminderReadBack() throws {
    let due = DateComponents(year: 2_026, month: 12, day: 23)
    let late = ReminderItem(id: "late", title: "late", calendarID: "home", due: due, isCompleted: true)
    let all = widgetEntries(try entries(), ticked: [late], calendar: try gregorian("UTC"))
    var state = SavedState()
    state.save(CalendarSet(id: "w", name: "Work", symbolName: nil, code: "WRK", calendarIDs: ["work"]))
    state.activeSetID = "w"
    let titles = { (state: SavedState, hiding: Set<WidgetPart>) in
        Set(WidgetShare.visible(all, calendars: calendars, state: state, hiding: hiding).map(\.title))
    }

    #expect(titles(SavedState(), []) == ["work", "home", "late"])
    #expect(titles(SavedState(), [.allDayReminders]) == ["work", "home"])
    #expect(titles(SavedState(), [.reminders]) == ["work", "home", "late"])
    #expect(titles(state, []) == ["work"])
}

/// The link to a day leads back to the start of that day, in the time zone of the device.
@Test(arguments: ["UTC", "Pacific/Auckland", "America/Los_Angeles"])
internal func dayLinkRoundTrip(zone: String) throws {
    let calendar = try gregorian(zone)
    let moment = midnight + hour
    let url = try #require(DayLink.url(for: moment, calendar: calendar))
    #expect(DayLink.day(from: url, calendar: calendar) == calendar.startOfDay(for: moment))
}

@Test
internal func dayLinkText() throws {
    #expect(DayLink.url(for: midnight, calendar: try gregorian("UTC"))?.absoluteString == "planner://day/2026-12-24")
}

@Test(arguments: [
    "planner://day/2026-13-40", "planner://day/today", "planner://week/2026-12-24", "https://day/2026-12-24",
])
internal func dayLinkRefuses(text: String) throws {
    #expect(DayLink.day(from: try #require(URL(string: text)), calendar: try gregorian("UTC")) == nil)
}

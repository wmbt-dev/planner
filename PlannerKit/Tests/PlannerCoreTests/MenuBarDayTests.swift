import Foundation
import PlannerCore
import Testing

private let hour = 3_600.0
/// Thursday 24 December 2026, 00:00 UTC.
private let midnightSeconds = 1_798_070_400.0
private let midnight = Date(timeIntervalSince1970: midnightSeconds)
private let link = URL(string: "https://meet.google.com/abc-defg-hij")

/// Events from "id start end", in hours after midnight, each with a call link; "nolink", "hidden" and
/// "reminder" after it change that.
private func entries(_ text: String) -> [TimelineEntry] {
    text.split(separator: "|").compactMap { row in
        let words = row.split(separator: " ").map(String.init)
        let times = words.compactMap { Double($0) }.map { midnight + $0 * hour }
        guard let id = words.first, let start = times.first, let end = times.last else {
            return nil
        }
        return TimelineEntry(
            id: id,
            title: id,
            kind: words.contains("reminder") ? .reminder : .event,
            interval: DateInterval(start: start, end: end),
            callURL: words.contains("nolink") ? nil : link,
            isHidden: words.contains("hidden")
        )
    }
}

private let day = entries("workshop 9 13 | standup 10 10.5 | lunch 12 13 nolink | secret 14 15 hidden")
    + entries("callback 14 14.5 reminder | review 16 17")

@Test(arguments: [
    // Before anything: the next to start.
    (8.0, "workshop"),
    // One is on.
    (9.5, "workshop"),
    // Two are on: the latest to have started.
    (10.25, "standup"),
    // The short one is over, the long one is still on; one without a link does not count.
    (12.5, "workshop"),
    // Nothing is on: the next with a link, not a hidden one and not a reminder.
    (14.25, "review"),
    (16.5, "review"),
])
internal func joinTargetsTheMeetingThatIsOnOrElseTheNext(at time: Double, id: String) {
    #expect(MenuBarDay.joinTarget(day, at: midnight + time * hour)?.id == id)
}

@Test
internal func nothingToJoinOnceTheLastMeetingIsOver() {
    let evening = 17.0

    #expect(MenuBarDay.joinTarget(day, at: midnight + evening * hour) == nil)
    let trip = TimelineEntry(id: "trip", title: "trip", callURL: link, isAllDay: true)
    #expect(MenuBarDay.joinTarget([trip], at: midnight) == nil)
}

@Test
internal func listsWhatIsLeftOfTodayAsTheLargeWidgetDoes() {
    let noon = 12.5
    let now = midnight + noon * hour
    let shown = MenuBarDay(day, at: now)

    // Over and hidden ones are left out; a reminder with a time stays until it is ticked.
    #expect(shown.rows.map(\.id) == ["workshop", "lunch", "callback", "review"])
    #expect(shown.rows == WidgetDay(day, at: now, size: .large).rows)
    #expect(shown.moreCount == 0)
    #expect(shown.join?.id == "workshop")
}

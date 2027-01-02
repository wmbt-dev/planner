import Foundation
import PlannerCore
import Testing

private let hour = 3_600.0
/// Thursday 24 December 2026, 00:00 UTC.
private let midnightSeconds = 1_798_070_400.0
private let midnight = Date(timeIntervalSince1970: midnightSeconds)
private let sizes: [String: WidgetSize] = [
    "small": .small, "medium": .medium, "large": .large, "rectangle": .lockRectangular, "count": .lockCount,
]

/// An all-day event, two reminders without a time, four events, a hidden one and two timed reminders.
private let day = [
    TimelineEntry(id: "birthday", title: "birthday", isAllDay: true),
    TimelineEntry(id: "invoice", title: "invoice", kind: .reminder, isOverdue: true),
    TimelineEntry(id: "done", title: "done", kind: .reminder, isCompleted: true),
] + entries("gym 17 18 | standup 9 9.5 | secret 9 10 hidden | review 10 11.5 | parcel 8 8.5 reminder")
    + entries("ticked 12 12.5 reminder done | lunch 12.5 13.5")

private func hours(_ text: some StringProtocol) -> [Date] {
    text.split(separator: " ").compactMap { Double($0) }.map { midnight + $0 * hour }
}

/// Timed entries from "id start end", in hours, with "reminder", "hidden" and "done" after it as needed.
private func entries(_ text: String) -> [TimelineEntry] {
    text.split(separator: "|").compactMap { row in
        let words = row.split(separator: " ").map(String.init)
        let times = hours(row)
        guard let id = words.first, let start = times.first, let end = times.last else {
            return nil
        }
        return TimelineEntry(
            id: id,
            title: id,
            kind: words.contains("reminder") ? .reminder : .event,
            interval: DateInterval(start: start, end: end),
            isHidden: words.contains("hidden"),
            isCompleted: words.contains("done")
        )
    }
}

/// A widget of a size at an hour; then the rows it lists, how many entries are left and how many are not listed.
@Test(arguments: [
    // The open reminder of 8:00 is still to do, so it stays first.
    ("small 7", "parcel standup | 6 5"),
    ("medium 7", "parcel standup review | 6 4"),
    // Entries without a time fill the rows that are left.
    ("large 7", "parcel standup review lunch gym birthday invoice | 6 0"),
    // An event shows until it ends, and not at the moment it does.
    ("medium 9.25", "parcel standup review | 6 4"),
    ("medium 9.5", "parcel review lunch | 5 3"),
    // The Lock Screen rectangle has the next event, not a reminder.
    ("rectangle 9.5", "review | 5 5"),
    ("count 9.5", " | 5 6"),
    // After the last event the reminders are what is left.
    ("large 18", "parcel birthday invoice | 2 0"),
])
internal func widgetDayRows(widget: String, expected: String) throws {
    let size = try #require(sizes[String(widget.prefix { $0 != " " })])
    let shown = WidgetDay(day, at: try #require(hours(widget).first), size: size)

    let rows = shown.rows.map(\.id).joined(separator: " ")
    #expect("\(rows) | \(shown.leftCount) \(shown.moreCount)" == expected)
    // The birthday and the overdue invoice; never the ticked reminder.
    #expect(shown.allDayCount == 2)
}

/// The seconds since the widget ticked "ticked", then the rows, how many entries are left and how many not listed.
@Test(arguments: [
    // Listed in its place, ticked, and neither left nor missing from the list.
    (0.5, "parcel standup review ticked lunch gym birthday | 6 1"),
    (1.0, "parcel standup review lunch gym birthday invoice | 6 0"),
])
internal func widgetDayKeepsATickedReminderForAMoment(seconds: Double, expected: String) throws {
    let now = try #require(hours("7").first)

    let shown = WidgetDay(day, at: now + seconds, size: .large, ticked: ["ticked": now])

    let rows = shown.rows.map(\.id).joined(separator: " ")
    #expect("\(rows) | \(shown.leftCount) \(shown.moreCount)" == expected)
    #expect(shown.allDayCount == 2)
    // The widget has an entry for the moment it leaves.
    let reloads = widgetReloads(day, after: now, before: now + hour, ticked: ["ticked": now])
    #expect(reloads == [now + JustCompleted.delay])
}

/// Overdue reminders of December, by the day each is due, the first one ticked by the widget a moment ago and so
/// on no day any more; then the rows of a medium widget, which lists three, in that moment, the ticked one with
/// a star, and the rows after it.
@Test(arguments: [
    // It is back in its place, first, and not after the others, out of sight.
    ("a 20 | b 21 | c 22 | d 23", "a* b c", "b c d"),
    ("b 21 | a 20 | c 22 | d 23", "a b* c", "a c d"),
    // One that was not listed is not listed now.
    ("d 23 | a 20 | b 21 | c 22", "a b c", "a b c"),
    // Due on the same day, they are in the order of their titles.
    ("b 21 | a 21 | c 21 | d 23", "a b* c", "a c d"),
    ("a 20", "a*", ""),
])
internal func widgetKeepsATickedOverdueReminderInItsPlace(overdue: String, during: String, after: String) throws {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = try #require(TimeZone(identifier: "UTC"))
    let now = try #require(hours("7").first)
    let reminders = overdue.split(separator: "|").compactMap { row -> ReminderItem? in
        let words = row.split(separator: " ")
        guard let name = words.first.map(String.init), let dueDay = words.last.flatMap({ Int($0) }) else {
            return nil
        }
        let due = DateComponents(year: 2_026, month: 12, day: dueDay)
        return ReminderItem(id: name, title: name, calendarID: "inbox", due: due)
    }
    var ticked = try #require(reminders.first)
    ticked.isCompleted = true
    // As the day is read after the tick: the open ones, in due order and then by title.
    let read = try reminders.dropFirst()
        .sorted { ($0.due?.day ?? 0, $0.title) < ($1.due?.day ?? 0, $1.title) }
        .map { item in
            let due = try #require(item.due.flatMap { calendar.date(from: $0) })
            return TimelineEntry(id: "\(item.id)@\(due.timeIntervalSince1970)", title: item.title, kind: .reminder)
        }
    let open = ReminderItem(id: "open", title: "open", calendarID: "inbox", due: ticked.due)
    let rows = { (shown: WidgetDay) in
        shown.rows.map { ReminderItem.id(ofEntryID: $0.id) + ($0.isCompleted ? "*" : "") }.joined(separator: " ")
    }

    // One that was unticked again, and one the day has already, are not added.
    let merged = widgetEntries(read, ticked: [ticked, open] + reminders.dropFirst(), calendar: calendar)

    let shown = WidgetDay(merged, at: now + 0.5, size: .medium, ticked: [ticked.id: now])
    #expect(rows(shown) == during)
    #expect(shown.leftCount == read.count)
    #expect(rows(WidgetDay(merged, at: now + 1, size: .medium, ticked: [ticked.id: now])) == after)
}

@Test
internal func widgetDayOfNothing() {
    let shown = WidgetDay([], at: midnight, size: .large)

    #expect(shown.rows.isEmpty)
    #expect(shown.allDayCount == 0)
    #expect(shown.mood == .nothingPlanned)
    // A day whose entries are all done or over has the happy wombat; one with something left has none.
    #expect(WidgetDay(day, at: midnight + hour, size: .large).mood == nil)
    #expect(WidgetDay(entries("ticked 9 10 reminder done"), at: midnight, size: .large).mood == .allDone)
    #expect(shown.leftCount == 0)
    #expect(shown.moreCount == 0)
}

/// Between two hours the widget changes at the expected hours.
@Test(arguments: [
    // Ends of events only; the hidden event and the reminders change nothing.
    ("0 24", "9.5 11.5 13.5 18"),
    // The bounds themselves are left out.
    ("9.5 13.5", "11.5"),
    ("18 24", ""),
])
internal func widgetReloadMoments(bounds: String, expected: String) throws {
    let range = hours(bounds)

    let moments = widgetReloads(day, after: try #require(range.first), before: try #require(range.last))

    #expect(moments == hours(expected))
}

@Test
internal func widgetReloadsFoldEqualEnds() {
    #expect(widgetReloads(entries("a 9 10 | b 9.5 10"), after: midnight, before: hours("24")[0]) == hours("10"))
}

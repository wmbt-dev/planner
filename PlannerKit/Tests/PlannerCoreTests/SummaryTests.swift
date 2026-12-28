import Foundation
import PlannerCore
import Testing

private let secondsPerMinute = 60.0
private let secondsPerDay = 86_400.0
private let monday = 2
private let timeStart = 11
private let timeEnd = 16
/// Weeks start on Monday, times are UTC.
private let utc: Calendar = {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = .gmt
    calendar.firstWeekday = monday
    return calendar
}()
/// Thursday 14 January 2027, 00:00 UTC.
private let thursdaySeconds = 1_799_884_800.0
private let thursday = Date(timeIntervalSince1970: thursdaySeconds)
private let calendars = [
    CalendarInfo(id: "work", name: "Work", colorHex: 0),
    CalendarInfo(id: "errands", name: "Errands", colorHex: 0, isReminderList: true),
]

private func time(_ minutes: Int) -> Date {
    thursday.addingTimeInterval(Double(minutes) * secondsPerMinute)
}

/// "09:00" of "2027-01-14T09:00:00".
private func clock(_ stamp: String?) -> String? {
    stamp.map { String(Array($0)[timeStart..<timeEnd]) }
}

/// Events from "start-end" in minutes after midnight, titled and identified by their start.
private func events(_ spans: String) -> [TimelineEntry] {
    spans.split(separator: " ").map { $0.split(separator: "-").compactMap { Int($0) } }.map { span in
        TimelineEntry(
            id: "real-\(span[0])",
            title: "Event \(span[0])",
            interval: DateInterval(start: time(span[0]), end: time(span[1])),
            calendarIDs: ["work"]
        )
    }
}

/// The interval of "start-end" in minutes after midnight.
private func span(_ minutes: String) -> DateInterval? {
    events(minutes).first?.interval
}

private func request(
    _ entries: [TimelineEntry],
    now: Int = 0,
    scope: SummaryScope = .today,
    weather: String? = nil
) -> SummaryRequest {
    SummaryRequest(
        scope: scope,
        days: [SummaryRequest.Day(date: thursday, entries: entries, weather: weather)],
        now: time(now),
        calendar: utc,
        locale: Locale(identifier: "en_GB"),
        calendars: calendars
    )
}

private func sent(_ request: SummaryRequest) throws -> SentSummary {
    try JSONDecoder().decode(SentSummary.self, from: Data(request.text.utf8))
}

/// Days are counted from Thursday the 14th; the week ends with Sunday the 17th.
@Test(arguments: [
    (SummaryScope.today, 0, [0]),
    (.tomorrow, 0, [1]),
    (.week, 0, [0, 1, 2, 3]),
    // On the last day of the week it is that day alone, and on the first all seven.
    (.week, 3, [3]),
    (.week, -3, [-3, -2, -1, 0, 1, 2, 3]),
])
internal func summaryScopeDays(scope: SummaryScope, today: Int, expected: [Int]) {
    // Late in the day: the days start at midnight all the same.
    let now = thursday.addingTimeInterval(Double(today) * secondsPerDay + secondsPerDay - 1)

    let days = scope.days(at: now, calendar: utc)

    #expect(days.map { Int($0.timeIntervalSince(thursday) / secondsPerDay) } == expected)
}

/// Times are minutes after midnight. Events get the ids e1, e2 and so on in order of start. The columns after
/// now: the free blocks, the overlapping pairs, and the first start with the last end.
@Test(arguments: [
    // Half an hour is no free block, an hour is; one event inside another is an overlap.
    ("540-570 600-690 630-660 750-810", 0, "11:30-12:30", "e2+e3", "09:00-13:30"),
    // A free block that is over is left out, one that is running stays.
    ("540-570 600-690 630-660 750-810", 760, "", "e2+e3", "09:00-13:30"),
    ("540-570 600-690 630-660 750-810", 720, "11:30-12:30", "e2+e3", "09:00-13:30"),
    // Events that touch do not overlap; three at once overlap in pairs.
    ("540-600 600-660", 0, "", "", "09:00-11:00"),
    ("540-660 570-600 580-590", 0, "", "e1+e2 e1+e3 e2+e3", "09:00-11:00"),
    ("", 0, "", "", "-"),
])
internal func summaryFacts(spans: String, now: Int, free: String, overlaps: String, range: String) throws {
    let facts = try #require(try sent(request(events(spans), now: now)).days.first).facts

    let blocks = facts.free.map { "\(clock($0["start"]) ?? "")-\(clock($0["end"]) ?? "")" }
    #expect(blocks.joined(separator: " ") == free)
    #expect(facts.overlaps.map { $0.joined(separator: "+") }.joined(separator: " ") == overlaps)
    #expect("\(clock(facts.first) ?? "")-\(clock(facts.last) ?? "")" == range)
    #expect(facts.events == spans.split(separator: " ").count)
}

/// A hidden event, an invitation with a call, an all-day event, an overdue reminder and a done one.
private func mixed() -> [TimelineEntry] {
    [
        TimelineEntry(
            id: "real-hidden",
            title: "Secret",
            interval: span("480-500"),
            isHidden: true
        ),
        TimelineEntry(
            id: "real-review",
            title: "Design review",
            interval: span("600-690"),
            calendarIDs: ["work"],
            location: "Room 4",
            joinService: "Zoom",
            callURL: URL(string: "https://zoom.example/j/123"),
            needsAnswer: true
        ),
        TimelineEntry(
            id: "real-birthday",
            title: "Mira's birthday",
            interval: DateInterval(start: thursday, duration: secondsPerDay),
            isAllDay: true
        ),
        TimelineEntry(
            id: "real-parcel",
            title: "Pick up parcel",
            kind: .reminder,
            interval: span("540-540"),
            calendarIDs: ["errands"],
            isOverdue: true
        ),
        TimelineEntry(id: "real-done", title: "Water plants", kind: .reminder, isCompleted: true, isOverdue: true),
    ]
}

/// What leaves the device, and what does not.
@Test
internal func summaryRequestLimits() throws {
    let asked = request(mixed(), now: 570, weather: "Rain, high 6°, low 1°")
    let day = try #require(try sent(asked).days.first)

    #expect(!asked.text.contains("Secret"))
    #expect(!asked.text.contains("zoom.example"))
    #expect(!asked.text.contains("real-"))
    // Untimed entries first, then by start; the short ids lead back to the entries.
    #expect(day.entries.map(\.title) == ["Mira's birthday", "Water plants", "Pick up parcel", "Design review"])
    #expect(asked.entries["e4"]?.id == "real-review")
    #expect(day.entries.map(\.calendar) == [nil, nil, "Errands", "Work"])
    #expect(day.entries.map(\.done) == [false, true, false, false])
    // At 09:30 the reminder due at 09:00 is behind the user; an all-day event never is.
    #expect(day.entries.map(\.past) == [false, false, true, false])
    #expect(day.entries.last?.place == "Room 4")
    #expect(day.entries.last?.call == "Zoom")
    #expect(day.facts.events == 2)
    #expect(day.facts.openReminders == 1)
    #expect(day.facts.needsAnswer == ["e4"])
    #expect(day.facts.overdue == ["e3"])
    #expect(day.date == "2027-01-14")
    #expect(day.weekday == "Thursday")
    #expect(day.weather == "Rain, high 6°, low 1°")
}

/// The key stands for the entries, not for the moment: the brief is written once for a day that does not change.
@Test(arguments: [
    ("540-570 600-660", 0, "540-570 600-660", 900, true),
    ("540-570 600-660", 0, "540-570 600-675", 0, false),
    ("540-570 600-660", 0, "540-570", 0, false),
])
internal func summaryKey(first: String, firstNow: Int, second: String, secondNow: Int, isSame: Bool) {
    let one = request(events(first), now: firstNow)
    let other = request(events(second), now: secondNow)

    #expect((one.key == other.key) == isSame)
    #expect(one.text != other.text)
    #expect(!one.key.isEmpty)
}

/// The request names "Event 540" e1 and "Event 600" e2. An empty text stands for no summary.
@Test(arguments: [
    // A mention of an entry that was not sent, or that the text does not name, is dropped.
    (#"{"summary": " Event 540 first. ", "mentions": ["e1", "e9", "e2"]}"#, "Event 540 first.", "real-540"),
    (#"{"summary": "Event 600, Event 540.", "mentions": ["e2", "e1"]}"#, "Event 600, Event 540.", "real-600 real-540"),
    (#"{"summary": "A quiet day.", "mentions": []}"#, "A quiet day.", ""),
    // Nothing to show: empty, or not the JSON asked for.
    (#"{"summary": "  ", "mentions": []}"#, "", ""),
    (#"{"summary": "No mentions."}"#, "", ""),
    ("A quiet day.", "", ""),
])
internal func summaryAnswer(answer: String, text: String, mentioned: String) {
    let summary = try? DaySummary(answer: answer, request: request(events("540-570 600-660")))

    #expect(summary?.text ?? "" == text)
    #expect((summary?.mentions.map(\.entryID) ?? []).joined(separator: " ") == mentioned)
}

/// A thousand characters are far more than the prompt allows for a day; a week may say more.
@Test(arguments: [(SummaryScope.today, false), (.week, true)])
internal func summaryLength(scope: SummaryScope, isRead: Bool) {
    let answer = #"{"summary": "\#(String(repeating: "long ", count: 200))", "mentions": []}"#

    let summary = try? DaySummary(answer: answer, request: request([], scope: scope))

    #expect((summary != nil) == isRead)
}

@Test
internal func summaryLinks() throws {
    let answer = #"{"summary": "Event 600, then Event 540.", "mentions": ["e2", "e1"]}"#
    let summary = try DaySummary(answer: answer, request: request(events("540-570 600-660")))

    let links = summary.linked.runs.compactMap { run in
        run.link.map { "\(String(summary.linked[run.range].characters)) \(DaySummary.mentionIndex(of: $0) ?? -1)" }
    }

    #expect(links == ["Event 600 0", "Event 540 1"])
    #expect(try DaySummary.mentionIndex(of: #require(URL(string: "https://example.com/1"))) == nil)
}

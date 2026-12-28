import Foundation
import PlannerCore
import Testing

private let hour = 3_600.0
private let utc: Calendar = {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = .gmt
    return calendar
}()
/// Thursday 24 December 2026, 09:20 UTC, in seconds.
private let nowSeconds = 1_798_104_000.0
private let now = Date(timeIntervalSince1970: nowSeconds)
/// Friday 25 December 2026, 13:00 UTC: 27 hours and 40 minutes later.
private let untilLunch = 99_600.0
private let lunch = now + untilLunch
private let calendars = [
    CalendarInfo(id: "home", name: "Home", colorHex: 0),
    CalendarInfo(id: "work", name: "Work", colorHex: 0, allowsModifications: false),
    CalendarInfo(id: "inbox", name: "Inbox", colorHex: 0, isReminderList: true),
]

/// An answer as the model gives it, with the fields a case is about; `null` and no repeat otherwise.
private func answer(
    kind: String = "event",
    start: String? = "2026-12-25T13:00:00",
    end: String? = nil,
    minutes: Int? = nil,
    isAllDay: Bool = false,
    calendar: String? = nil
) -> String {
    func json(_ value: String?) -> String {
        value.map { "\"\($0)\"" } ?? "null"
    }
    return """
        {
            "kind": "\(kind)", "title": "Lunch with Mira", "start": \(json(start)), "end": \(json(end)),
            "durationMinutes": \(minutes.map(String.init) ?? "null"), "isAllDay": \(isAllDay),
            "calendar": \(json(calendar)), "location": "Lumen", "repeats": "none"
        }
        """
}

private func all(_ answers: [String]) throws -> [ParsedEntry] {
    let whole = "{\"entries\": [\(answers.joined(separator: ","))]}"
    return try ParsedEntry.all(answer: whole, day: now, now: now, calendar: utc, calendars: calendars)
}

private func parsed(_ answer: String) throws -> ParsedEntry {
    try #require(try all([answer]).first)
}

@Test
internal func textCanAskForSeveralEntries() throws {
    let entries = try all([answer(), answer(kind: "reminder")])

    #expect(entries.map(\.draft.kind) == [.event, .reminder])
    #expect(throws: (any Error).self) { try all([]) }
}

/// The answer, then the hours from the start to the end, the calendar and the problems of the event draft.
@Test(arguments: [
    (answer(minutes: 90), 1.5, String?.none, [ParsedEntry.Problem]()),
    (answer(end: "2026-12-25T15:00:00", minutes: 90), 2.0, nil, []),
    (answer(), 1.0, nil, []),
    (answer(calendar: "home"), 1.0, "home", []),
    (answer(end: "2026-12-25T12:00:00"), 1.0, nil, [.endBeforeStart]),
    (answer(minutes: -30), 1.0, nil, [.endBeforeStart]),
    // Read-only, and a reminder list: neither takes a new event.
    (answer(calendar: "Work"), 1.0, nil, [.unknownCalendar("Work")]),
    (answer(calendar: "Inbox"), 1.0, nil, [.unknownCalendar("Inbox")]),
])
internal func eventDraftFromAnAnswer(
    answer: String,
    hours: Double,
    calendarID: String?,
    problems: [ParsedEntry.Problem]
) throws {
    let entry = try parsed(answer)
    guard case .event(let draft) = entry.draft else {
        Issue.record("Not an event")
        return
    }

    #expect(draft.title == "Lunch with Mira")
    #expect(draft.start == lunch)
    #expect(draft.end == lunch + hours * hour)
    #expect(draft.calendarID == calendarID)
    #expect(entry.problems == problems)
    #expect((entry.note == nil) == problems.isEmpty)
}

/// Without a date the model can use, the event is the usual draft for the day on screen.
@Test(arguments: [nil, "next week", "2026-13-45T13:00:00", "2026-12-25"])
internal func eventWithoutAReadableDateKeepsTheUsualTimes(start: String?) throws {
    let entry = try parsed(answer(start: start, minutes: 90))
    var usual = EventDraft(day: now, now: now, calendar: utc)
    usual.title = "Lunch with Mira"
    usual.location = "Lumen"

    #expect(entry.draft == .event(usual))
    #expect(entry.problems == [.noDate])
}

@Test
internal func allDayEventStartsAtMidnight() throws {
    let entry = try parsed(answer(start: "2026-12-25T00:00:00", isAllDay: true))
    guard case .event(let draft) = entry.draft else {
        Issue.record("Not an event")
        return
    }

    #expect(draft.isAllDay)
    #expect(draft.start == utc.startOfDay(for: lunch))
    #expect(entry.problems.isEmpty)
}

/// The start and whether it has no time, then whether the reminder has a due day and a due time.
@Test(arguments: [
    ("2026-12-25T13:00:00", false, true, true), ("2026-12-25T00:00:00", true, true, false), (nil, false, false, false),
])
internal func reminderDraftFromAnAnswer(start: String?, isAllDay: Bool, hasDay: Bool, hasTime: Bool) throws {
    let entry = try parsed(answer(kind: "reminder", start: start, isAllDay: isAllDay, calendar: "inbox"))
    guard case .reminder(let draft) = entry.draft else {
        Issue.record("Not a reminder")
        return
    }

    #expect(draft.title == "Lunch with Mira")
    #expect(draft.listID == "inbox")
    #expect((draft.dueDay != nil) == hasDay)
    #expect((draft.dueTime != nil) == hasTime)
    #expect(draft.dueTime == nil || draft.dueTime == lunch)
    // A reminder needs no date.
    #expect(entry.problems.isEmpty)
}

@Test
internal func reminderListHasToAcceptChanges() throws {
    #expect(try parsed(answer(kind: "reminder", calendar: "Home")).problems == [.unknownCalendar("Home")])
}

@Test(arguments: ["", "Sorry, I cannot help with that.", "{\"kind\": \"event\"}", "[]"])
internal func answerThatIsNotTheSchemaThrows(answer: String) {
    #expect(throws: (any Error).self) { try parsed(answer) }
}

@Test
internal func instructionsNameTheMomentAndOnlyWhatAcceptsChanges() {
    let text = TextEntryPrompt.instructions(
        now: now,
        calendar: utc,
        locale: Locale(identifier: "en_GB"),
        calendars: calendars,
        rules: "Be brief."
    )

    #expect(text.contains("Now: 2026-12-24T09:20:00 (Thursday), time zone GMT, locale en_GB."))
    #expect(text.contains("Calendars for events: \"Home\"."))
    #expect(text.contains("Reminder lists: \"Inbox\"."))
    #expect(!text.contains("\"Work\""))
    #expect(text.hasSuffix("\n\nBe brief."))
}

@Test
internal func instructionsNameTheClickedTime() {
    let text = TextEntryPrompt.clicked(now.addingTimeInterval(172_800), calendar: utc)

    #expect(text.hasPrefix("\n\nThe user clicked 2026-12-26T09:20:00 on the calendar"))
}

@Test
internal func schemaIsJSONThatRequiresEveryProperty() throws {
    let schema = try JSONSerialization.jsonObject(with: Data(TextEntryPrompt.schema.utf8)) as? [String: Any]
    let properties = schema?["properties"] as? [String: Any]

    let entries = properties?["entries"] as? [String: Any]
    let item = entries?["items"] as? [String: Any]
    let fields = item?["properties"] as? [String: Any]

    #expect(Set(schema?["required"] as? [String] ?? []) == Set(properties.map { Array($0.keys) } ?? ["none"]))
    #expect(Set(item?["required"] as? [String] ?? []) == Set(fields.map { Array($0.keys) } ?? ["none"]))
}

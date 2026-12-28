import Foundation
import PlannerCore
import Testing

private let utc: Calendar = {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = .gmt
    return calendar
}()
private let hour = 3_600.0
private let startSeconds = 1_798_127_100.0
private let start = Date(timeIntervalSince1970: startSeconds)

/// A rule as EventKit gives it, and the choice the editor shows for it.
@Test(arguments: [
    (EntryRepeat.Frequency.daily, 1, true, EntryRepeat.daily),
    (.weekly, 1, true, .weekly),
    (.weekly, 2, true, .everyTwoWeeks),
    (.monthly, 1, true, .monthly),
    (.yearly, 1, true, .yearly),
    (.weekly, 3, true, .custom),
    (.daily, 2, true, .custom),
    (.weekly, 1, false, .custom),
])
internal func ruleBecomesAChoice(
    frequency: EntryRepeat.Frequency,
    interval: Int,
    isPlain: Bool,
    expected: EntryRepeat
) {
    #expect(EntryRepeat(frequency: frequency, interval: interval, isPlain: isPlain) == expected)
}

@Test
internal func everyChoiceOfTheMenuSavesARuleThatReadsBackAsItself() {
    for choice in EntryRepeat.choices {
        let read = choice.rule.map { EntryRepeat(frequency: $0.frequency, interval: $0.interval, isPlain: true) }

        #expect(read == (choice == .never ? nil : choice))
        #expect(!choice.title.isEmpty)
    }
    #expect(EntryRepeat.custom.rule == nil)
}

/// An alarm's date and offset as EventKit stores them, and the alert.
@Test(arguments: [
    (nil, -900.0, EntryAlert.before(900)),
    (nil, 0.0, .before(0)),
    (nil, 32_400.0, .before(-32_400)),
    (start, 0.0, .onDate(start)),
    (start, -900.0, .onDate(start)),
])
internal func alarmBecomesAnAlert(absoluteDate: Date?, relativeOffset: Double, expected: EntryAlert) {
    #expect(EntryAlert(absoluteDate: absoluteDate, relativeOffset: relativeOffset) == expected)
}

@Test
internal func offeredAlertsGoFromTheStartToTwoDaysBefore() {
    #expect(EntryAlert.offsets == [0, 300, 600, 900, 1_800, 3_600, 7_200, 86_400, 172_800])
}

@Test(arguments: [
    (0, ReminderDraft.Priority.unset), (1, .high), (3, .high), (4, .high), (5, .medium), (6, .low), (9, .low),
])
internal func priorityOfALevel(level: Int, expected: ReminderDraft.Priority) {
    #expect(ReminderDraft.Priority(level: level) == expected)
}

/// What is typed into the URL field, whether the draft can be saved, and the link that is.
@Test(arguments: [
    ("", true, nil),
    ("  ", true, nil),
    ("https://example.com/a?b=1", true, "https://example.com/a?b=1"),
    (" example.com/room ", true, "https://example.com/room"),
    ("mailto:someone@example.com", true, "mailto:someone@example.com"),
    ("not a link", false, nil),
])
internal func typedURL(text: String, isValid: Bool, expected: String?) {
    var event = EventDraft(start: start, end: start)
    event.title = "Lunch"
    event.calendarID = "home"
    event.link = text
    var reminder = ReminderDraft(dueDay: nil)
    reminder.title = "Milk"
    reminder.listID = "inbox"
    reminder.link = text

    #expect(event.isValid == isValid)
    #expect(reminder.isValid == isValid)
    #expect(event.url?.absoluteString == expected)
    #expect(reminder.url?.absoluteString == expected)
}

@Test
internal func newEventIsInTheZoneOfTheCalendarAndAnExistingOneKeepsItsTimes() {
    let new = EventDraft(day: start, now: start, calendar: utc)
    let existing = EventDraft(start: start, end: start + hour)
    let backwards = EventDraft(start: start, end: start - hour)

    #expect(new.timeZoneID == "GMT")
    #expect(existing.start == start)
    #expect(existing.end == start + hour)
    #expect(existing.timeZoneID == nil)
    #expect(backwards.end == start)
}

/// Due components as EventKit gives them: a draft read from them gives the same ones back.
@Test(arguments: [
    nil,
    DateComponents(year: 2_026, month: 12, day: 24),
    DateComponents(year: 2_026, month: 12, day: 24, hour: 7, minute: 5),
    DateComponents(year: 2_026, month: 12, day: 24, hour: 0, minute: 0),
])
internal func dueComponentsReadBackAsTheyWere(due: DateComponents?) {
    let draft = ReminderDraft(due: due, timeZone: .gmt)

    #expect(draft.due(timeZone: .gmt) == due)
    #expect((draft.dueTime != nil) == (due?.hour != nil))
}

@Test
internal func dueOnADayIsThatDayWhateverZoneTheComponentsName() throws {
    var due = DateComponents(year: 2_026, month: 12, day: 24)
    due.timeZone = try #require(TimeZone(identifier: "Asia/Tokyo"))

    let read = ReminderDraft(due: due, timeZone: .gmt).due(timeZone: .gmt)

    #expect(read == DateComponents(year: 2_026, month: 12, day: 24))
}

@Test
internal func reminderWithoutADayHasNoTimeAndDoesNotRepeat() {
    var draft = ReminderDraft(dueDay: start)
    draft.dueTime = start
    draft.repeats = .weekly

    draft.dueDay = nil

    #expect(draft.dueTime == nil)
    #expect(draft.repeats == .never)
}

@Test
internal func switchingTheKindKeepsWhatBothHave() {
    var event = EventDraft(day: start, now: start, calendar: utc)
    event.title = "Dentist"
    event.link = "example.com"
    event.notes = "Bring the card"
    event.location = "Main Street"
    var reminder = ReminderDraft(dueDay: start)
    reminder.priority = .high

    reminder.adopt(event)
    reminder.title = "Call the dentist"
    event.adopt(reminder)

    #expect(reminder.link == "example.com")
    #expect(reminder.notes == "Bring the card")
    #expect(reminder.priority == .high)
    #expect(event.title == "Call the dentist")
    #expect(event.location == "Main Street")
    #expect(EntryDraft.event(event).kind == .event)
    #expect(EntryDraft.reminder(reminder).title == "Call the dentist")
}

@Test
internal func titleAndValidityOfEitherKind() {
    var draft = EntryDraft.reminder(ReminderDraft(dueDay: nil))
    #expect(!draft.isValid)

    draft.title = "Milk"

    #expect(draft.title == "Milk")
    #expect(draft.kind == .reminder)
    var event = EventDraft(start: start, end: start)
    event.calendarID = "home"
    draft = .event(event)
    draft.title = "Lunch"
    #expect(draft.isValid)
}

/// The ids the calendar store gives entries, and one of a fixture.
@Test(arguments: [
    ("ABC:123@1798127100.0", "ABC:123", 1_798_127_100.0),
    ("someone@example.com-7@-3600.5", "someone@example.com-7", -3_600.5),
    ("standup", nil, 0.0),
    ("mail@example.com", nil, 0.0),
])
internal func sourceOfAnEntry(id: String, identifier: String?, seconds: Double) {
    let source = EntryDetails.source(of: TimelineEntry(id: id, title: ""))

    #expect(source?.identifier == identifier)
    #expect(source?.moment == identifier.map { _ in Date(timeIntervalSince1970: seconds) })
}

/// Which fields are written: all of a new item, and only the changed ones of an existing one.
@Test(arguments: [(false, false, ["title", "notes"]), (true, false, []), (true, true, ["notes"])])
internal func onlyChangedFieldsAreWritten(isExisting: Bool, editsNotes: Bool, expected: [String]) {
    var before = EventDraft(start: start, end: start)
    before.title = "Lunch"
    var draft = before
    if editsNotes {
        draft.notes = "Bring cash"
    }
    let changes = DraftChanges(draft, since: isExisting ? before : nil)
    var written: [String] = []

    changes.apply(\.title) { _ in written.append("title") }
    changes.apply(\.notes) { _ in written.append("notes") }

    #expect(written == expected)
}

@Test
internal func detailsWithoutTheStoreAreReadOnly() {
    let interval = DateInterval(start: start, duration: hour)
    let standup = TimelineEntry(
        id: "standup",
        title: "Stand-up",
        interval: interval,
        calendarIDs: ["work"],
        location: "Room 2"
    )
    let event = EntryDetails(showing: standup, on: start)
    let reminder = EntryDetails(
        showing: TimelineEntry(id: "milk", title: "Milk", kind: .reminder, calendarIDs: ["inbox"]),
        on: start
    )
    var expectedEvent = EventDraft(start: start, end: start + hour)
    expectedEvent.title = "Stand-up"
    expectedEvent.calendarID = "work"
    expectedEvent.location = "Room 2"
    var expectedReminder = ReminderDraft(dueDay: start)
    expectedReminder.title = "Milk"
    expectedReminder.listID = "inbox"

    #expect(event.draft == .event(expectedEvent))
    #expect(reminder.draft == .reminder(expectedReminder))
    #expect(!event.isEditable)
    #expect(!event.isRepeating)
    #expect(event.myStatus == nil)
}

@Test
internal func myStatusIsThatOfTheInviteeWhoIsTheUser() {
    let details = EntryDetails(
        draft: .event(EventDraft(start: start, end: start)),
        isEditable: true,
        invitees: [
            EntryDetails.Participant(id: 0, name: "Ann", status: .declined),
            EntryDetails.Participant(id: 1, name: "Me", status: .tentative, isCurrentUser: true),
        ]
    )

    #expect(details.myStatus == .tentative)
    #expect(details.myStatus?.title == "Maybe")
}

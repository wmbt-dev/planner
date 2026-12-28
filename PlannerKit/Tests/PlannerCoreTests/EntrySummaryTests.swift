import Foundation
import PlannerCore
import Testing

private let hour = 3_600.0
private let morning = 8.0
/// 15 January 2027, 08:00 in Greenwich, in seconds.
private let eightOClock = 1_800_000_000.0
private let start = Date(timeIntervalSince1970: eightOClock)
private let midnight = start - morning * hour
private let call = URL(string: "https://zoom.us/j/1")

private func event(
    _ title: String,
    hours: Double = 1,
    isAllDay: Bool = false,
    location: String = "",
    notes: String = ""
) -> EntryDetails {
    var draft = EventDraft(start: isAllDay ? midnight : start, end: (isAllDay ? midnight : start) + hours * hour)
    draft.title = title
    draft.isAllDay = isAllDay
    draft.location = location
    draft.notes = notes
    return EntryDetails(draft: .event(draft), isEditable: true)
}

private func reminder(_ title: String, dueDay: Date?, hasTime: Bool = false, notes: String = "") -> EntryDetails {
    var draft = ReminderDraft(dueDay: dueDay)
    draft.title = title
    draft.dueTime = hasTime ? dueDay : nil
    draft.notes = notes
    return EntryDetails(draft: .reminder(draft), isEditable: true)
}

@Test(arguments: [
    (event("Standup"), nil, "Standup\nJan 15, 2027, 8:00 – 9:00 AM"),
    // Everything there is, in order; the notes as they are shown, not as HTML or Markdown.
    (
        event(" Review ", location: "Room 4", notes: "<p>Bring <b>slides</b></p>"),
        call,
        "Review\nJan 15, 2027, 8:00 – 9:00 AM\nRoom 4\nhttps://zoom.us/j/1\nBring slides"
    ),
    (event("Notes", notes: "**Agenda**\n\nBudget"), nil, "Notes\nJan 15, 2027, 8:00 – 9:00 AM\nAgenda\nBudget"),
    // Until the last second of its day, as EventKit has it.
    (event("Holiday", hours: 23.999, isAllDay: true), nil, "Holiday\nJan 15, 2027, All-day"),
    (event("Trip", hours: 71.999, isAllDay: true), nil, "Trip\nJan 15 – 17, 2027, All-day"),
    (event("Overnight", hours: 20), nil, "Overnight\nJan 15, 2027 at 8:00 AM – Jan 16, 2027 at 4:00 AM"),
    (reminder("Call Sam", dueDay: start, hasTime: true), nil, "Call Sam\nJan 15, 2027 at 8:00 AM"),
    (reminder("Pay rent", dueDay: midnight, notes: "Landlord"), nil, "Pay rent\nJan 15, 2027\nLandlord"),
    (reminder("Someday", dueDay: nil), nil, "Someday"),
])
internal func summaryHasALineForEachThingTheEntryHas(details: EntryDetails, callURL: URL?, expected: String) {
    let summary = details.summary(callURL: callURL, locale: Locale(identifier: "en_US"), timeZone: .gmt)

    // The system puts narrow and thin spaces around times and dashes.
    #expect(summary.replacing(/[\u{202F}\u{2009}\u{00A0}]/, with: " ") == expected)
}

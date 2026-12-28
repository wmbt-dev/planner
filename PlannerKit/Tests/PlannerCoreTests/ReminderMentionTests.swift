import Foundation
import PlannerCore
import Testing

private let milk = "planner://reminder?id=milk"
private let keys = "planner://reminder?id=keys"

@Test(arguments: [
    ("", [String]()),
    ("Bring the slides", []),
    (milk, ["milk"]),
    ("Bring the slides\n\(milk)\n\(keys)", ["milk", "keys"]),
    // Once, however often the notes name it.
    ("\(milk)\n\(keys)\n\(milk)", ["milk", "keys"]),
    // What Planner Dev wrote is the same reminder.
    ("planner-dev://reminder?id=milk\n\(milk)", ["milk"]),
    // As Google and Exchange keep notes.
    ("<p>Bring the slides</p><a href=\"\(milk)\">\(milk)</a><br>\(keys)<br>", ["milk", "keys"]),
    // Other links are not mentions.
    ("planner://event?id=milk https://example.com/reminder?id=milk planner://day/2026-12-24", []),
])
internal func findsMentionedReminders(notes: String, ids: [String]) {
    #expect(ReminderMention.ids(in: notes) == ids)
}

@Test(arguments: [
    ("", milk),
    ("Bring the slides", "Bring the slides\n\(milk)"),
    ("Bring the slides\n", "Bring the slides\n\(milk)"),
    (keys, "\(keys)\n\(milk)"),
    // Mentioned already, by either app: nothing is added.
    ("Bring the slides\n\(milk)", "Bring the slides\n\(milk)"),
    ("planner-dev://reminder?id=milk", "planner-dev://reminder?id=milk"),
])
internal func mentionIsAddedOnceAsTheLastLine(notes: String, expected: String) {
    #expect(ReminderMention.adding("milk", to: notes) == expected)
}

/// An identifier with what a URL escapes is read back as it was.
@Test(arguments: ["abc123@google.com", "AAMkAGI2+TG9/3Qa==", "a&b=c d"])
internal func mentionKeepsTheIdentifier(id: String) {
    let notes = ReminderMention.adding(id, to: "Bring the slides")

    #expect(ReminderMention.ids(in: notes) == [id])
    #expect(notes.split(separator: "\n").count == 2)
}

@Test(arguments: [
    ("Bring the slides", "Bring the slides"),
    ("Bring the slides\n\n\(milk)\n\(keys)", "Bring the slides"),
    ("\(milk)\nBring the slides\n  \(keys)  \nAsk about the budget", "Bring the slides\nAsk about the budget"),
    (milk, ""),
    // Only a line that is nothing but the mention goes.
    ("See \(milk) first", "See \(milk) first"),
    ("  indented stays", "  indented stays"),
])
internal func detailsHideTheLinesThatOnlyMention(notes: String, shown: String) {
    #expect(ReminderMention.hidingMentions(in: notes) == shown)
}

@Test(arguments: [(0, String?.none), (1, "1 reminder"), (2, "2 reminders"), (11, "11 reminders")])
internal func linkedRemindersAreCountedInWords(count: Int, label: String?) {
    #expect(ReminderMention.label(count: count) == label)
}

/// The entry of an event carries the reminders its notes mention; a merged duplicate, the most of its copies.
@Test
internal func entryCountsTheRemindersItsNotesMention() throws {
    let start = Date(timeIntervalSince1970: 1_798_102_800)
    let day = DateInterval(start: start, duration: 3_600)
    let calendar = Calendar(identifier: .gregorian)
    func event(_ id: String, title: String, calendarID: String, notes: String?) -> EventSnapshot {
        EventSnapshot(id: id, title: title, start: start, end: day.end, calendarID: calendarID, notes: notes)
    }
    let events = [
        event("plain", title: "Lunch", calendarID: "home", notes: "Bring the slides"),
        event("none", title: "Walk", calendarID: "home", notes: nil),
        event("copy", title: "Review", calendarID: "home", notes: nil),
        event("linked", title: "Review", calendarID: "work", notes: "Agenda\n\(milk)\n\(keys)\n\(milk)"),
    ]

    let entries = dayEntries(events: events, reminders: [], on: day, today: start, calendar: calendar)

    #expect(Dictionary(uniqueKeysWithValues: entries.map { ($0.title, $0.linkedReminders.count) })
        == ["Lunch": 0, "Walk": 0, "Review": 2])
    let merged = try #require(entries.first { $0.title == "Review" })
    #expect(merged.copy(in: "work").linkedReminders == ReminderMention.ids(in: "\(milk)\n\(keys)"))
}

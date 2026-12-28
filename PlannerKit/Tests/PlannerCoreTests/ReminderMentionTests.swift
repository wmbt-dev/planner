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

import Foundation
import PlannerCore
import Testing

/// Friday 15 January 2027, 08:00 UTC.
private let dueSeconds = 1_800_000_000.0

private func details(
    hasDay: Bool = false,
    hasTime: Bool = false,
    link: String = "",
    notes: String = ""
) -> ReminderDraft {
    var draft = ReminderDraft(dueDay: hasDay ? Date(timeIntervalSince1970: dueSeconds) : nil)
    draft.dueTime = hasTime ? draft.dueDay : nil
    draft.link = link
    draft.notes = notes
    return draft
}

private func item(_ title: String, isCompleted: Bool = false) -> ReminderItem {
    ReminderItem(id: title, title: title, calendarID: "home", isCompleted: isCompleted)
}

@Test
internal func aListIsAHeadingAndATaskItemForEachReminderInOrder() {
    let text = ReminderMarkdown.text(
        listName: "🏠 Home",
        reminders: [item("Buy milk"), item("Call Anna", isCompleted: true), item("Water the plants")]
    )

    #expect(text == "## 🏠 Home\n\n- [ ] Buy milk\n- [x] Call Anna\n- [ ] Water the plants")
}

@Test
internal func aListWithNoRemindersIsOnlyItsHeading() {
    #expect(ReminderMarkdown.text(listName: "Home", reminders: []) == "## Home")
}

@Test(arguments: [
    ("Buy milk (2%) + eggs, at 5:30!", "Buy milk (2%) + eggs, at 5:30!"),
    ("Read *Dune* and **more**", #"Read \*Dune\* and \*\*more\*\*"#),
    ("rename user_id to _id_", #"rename user\_id to \_id\_"#),
    ("Run `swift test`", #"Run \`swift test\`"#),
    ("[draft] reply [x](y)", #"\[draft\] reply \[x\](y)"#),
    ("Remove <b> and <!-- notes -->", #"Remove \<b> and \<!-- notes -->"#),
    ("# not a heading #", "\\# not a heading \\#"),
    ("~~done~~", #"\~\~done\~\~"#),
    (#"C:\Users\me"#, #"C:\\Users\\me"#),
    // An ampersand only where it starts an entity.
    ("R&amp;D for A & B, AT&T", #"R\&amp;D for A & B, AT&T"#),
    ("&copy; &#65; &;", "\\&copy; &\\#65; &;"),
    // A title is one line.
    ("first\nsecond\r\nthird", "first second third"),
    ("", ""),
])
internal func aTitleIsEscapedToReadAsPlainText(title: String, expected: String) {
    #expect(ReminderMarkdown.text(listName: title, reminders: [item(title)]) == "## \(expected)\n\n- [ ] \(expected)")
}

@Test(arguments: [
    // Nothing to add.
    (details(), ""),
    (details(hasDay: true), "\n  - Due: Jan 15, 2027"),
    (details(hasDay: true, hasTime: true), "\n  - Due: Jan 15, 2027 at 8:00 AM"),
    // A link is not escaped.
    (details(link: "https://example.com/a_b?q=*1"), "\n  - URL: <https://example.com/a_b?q=*1>"),
    (details(notes: "Gate code 4711"), "\n  - Notes: Gate code 4711"),
    // Every line stays in the item and reads as plain text.
    (
        details(notes: "Sam_K &amp; co\n\n  indented\n+ plus\n> quoted\n1. first\n2) second\n| a | b |\n==="),
        "\n  - Notes: Sam\\_K \\&amp; co\n    indented\n    \\+ plus\n    \\> quoted\n    1\\. first\n    2\\) second"
            + "\n    \\| a | b |\n    \\==="
    ),
    (details(notes: " \n "), ""),
    (
        details(hasDay: true, hasTime: true, link: "https://example.com", notes: "Bring the keys"),
        "\n  - Due: Jan 15, 2027 at 8:00 AM\n  - URL: <https://example.com>\n  - Notes: Bring the keys"
    ),
])
internal func aReminderWithDetailsHasThoseItHasUnderItsItem(details: ReminderDraft, expected: String) {
    let text = ReminderMarkdown.text(
        listName: "Home",
        reminders: [item("Call Sam", isCompleted: true), item("Buy milk")],
        details: ["Call Sam": details],
        locale: Locale(identifier: "en_US"),
        timeZone: .gmt
    )

    // The system puts narrow and thin spaces around times.
    let plain = text.replacing(/[\u{202F}\u{2009}\u{00A0}]/, with: " ")
    #expect(plain == "## Home\n\n- [x] Call Sam\(expected)\n- [ ] Buy milk")
}

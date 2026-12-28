import PlannerCore
import Testing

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
    // A title is one line.
    ("first\nsecond\r\nthird", "first second third"),
    ("", ""),
])
internal func aTitleIsEscapedToReadAsPlainText(title: String, expected: String) {
    #expect(ReminderMarkdown.text(listName: title, reminders: [item(title)]) == "## \(expected)\n\n- [ ] \(expected)")
}

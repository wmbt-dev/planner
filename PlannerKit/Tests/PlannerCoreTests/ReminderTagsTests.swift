import PlannerCore
import Testing

private let link = "planner://event?id=standup"

@Test(arguments: [
    ("", [String]()),
    ("Bring the slides", []),
    ("#work", ["work"]),
    ("Bring the slides\n#work #urgent", ["work", "urgent"]),
    // Only the last line holds tags.
    ("#work\nBring the slides", []),
    // A heading, a word among the tags and a bare "#" are no tags.
    ("# Work", []),
    ("#work soon", []),
    ("#", []),
    // The link to an event is added after the tags, and blank lines do not count.
    ("Bring the slides\n#work\n\(link)\n\n", ["work"]),
    ("Bring the slides\n\(link)", []),
    ("#work\r\n", ["work"]),
])
internal func readsTagsOfLastLine(notes: String, tags: [String]) {
    #expect(ReminderTags.tags(in: notes) == tags)
}

@Test(arguments: [
    ("", ["work"], "#work"),
    ("Bring the slides", ["work", "urgent"], "Bring the slides\n#work #urgent"),
    ("Bring the slides\n", ["work"], "Bring the slides\n\n#work"),
    // In place of the line there is, with what follows it kept.
    ("Bring the slides\n#home\n\(link)", ["work"], "Bring the slides\n#work\n\(link)"),
    ("Line one\r\nLine two\r\n#home", ["work"], "Line one\r\nLine two\r\n#work"),
    // After a link when there was no tag line.
    ("Bring the slides\n\(link)", ["work"], "Bring the slides\n\(link)\n#work"),
    // No tags take the line out, and only the line.
    ("Bring the slides\n#home", [], "Bring the slides"),
    ("#home\n\(link)", [], link),
    ("#home", [], ""),
    ("Bring the slides", [], "Bring the slides"),
    // As typed: with "#" or without, each once.
    ("", ["#work", "work", "two words"], "#work #two #words"),
])
internal func writesTagsWithoutDisturbingNotes(notes: String, tags: [String], expected: String) {
    let written = ReminderTags.setting(tags, in: notes)

    #expect(written == expected)
    #expect(ReminderTags.tags(in: written) == ReminderTags.words(in: tags.joined(separator: " ")))
}

/// The notes field shows the notes without the tag line, and what is typed there keeps the tags.
@Test(arguments: [
    // notes, shown, typed over that, stored
    ("Bring the slides\n#work", "Bring the slides", "Bring the slides\n", "Bring the slides\n\n#work"),
    ("Bring the slides\n#work\n\(link)", "Bring the slides\n\(link)", "Slides\n\(link)", "Slides\n\(link)\n#work"),
    ("#work", "", "Call first", "Call first\n#work"),
    ("#work", "", "", "#work"),
    ("Bring the slides", "Bring the slides", "", ""),
    // Tags typed as the last line of the notes join the others.
    ("Slides\n#work", "Slides", "Slides\n#urgent #work", "Slides\n#work #urgent"),
])
internal func notesFieldHidesAndKeepsTags(notes: String, shown: String, typed: String, stored: String) {
    #expect(ReminderTags.hidingTags(in: notes) == shown)
    #expect(ReminderTags.notes(notes, showing: typed) == stored)
    // What is typed is what the field shows next, unless it was tags.
    if ReminderTags.tags(in: typed).isEmpty {
        #expect(ReminderTags.hidingTags(in: stored) == typed)
    }
}

@Test(arguments: [
    ("work, #urgent  home", ["work", "urgent", "home"]),
    ("", []),
    ("# ,", []),
])
internal func readsTypedTags(text: String, tags: [String]) {
    #expect(ReminderTags.words(in: text) == tags)
}

@Test(arguments: [("Work", "Work"), (" #home  chores ", "home-chores"), ("  ", nil)] as [(String, String?)])
internal func categoryIsOneTag(name: String, tag: String?) {
    #expect(ReminderTags.tag(from: name) == tag)
}

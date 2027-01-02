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
    // A "#word" line of the notes that is last once the tags are gone stays text, behind a backslash.
    ("#reference\n#work", [], "\\#reference"),
    ("Call\n  #a #b\n#work\n\(link)", [], "Call\n  \\#a #b\n\(link)"),
    // As typed: with "#" or without, each once.
    ("", ["#work", "work", "two words"], "#work #two #words"),
    // A last line of nothing but backslashes is text, and stays whole.
    ("\\", ["work"], "\\\n#work"),
    ("Slides\n\\ #a", ["work"], "Slides\n\\ #a\n#work"),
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
    // The notes field makes no tags: a "#word" line typed there stays text, while it is typed too.
    ("Slides\n#work", "Slides", "Slides\n#urgent #work", "Slides\n#urgent #work\n#work"),
    ("Slides\n#work", "Slides", "Slides\n#u", "Slides\n#u\n#work"),
    ("Slides", "Slides", "Slides\n#u", "Slides\n\\#u"),
    ("Slides", "Slides", "Slides\n#1 priority", "Slides\n#1 priority"),
    ("Slides", "Slides", "Slides\n#urgent", "Slides\n\\#urgent"),
    ("", "", "#urgent", "\\#urgent"),
    // The backslash is not shown, and goes when the line is no longer one of tags.
    ("Slides\n\\#u", "Slides\n#u", "Slides\n#u ", "Slides\n\\#u "),
    ("Slides\n\\#1", "Slides\n#1", "Slides\n#1 priority", "Slides\n#1 priority"),
    // A backslash the user typed there is kept and shown.
    ("", "", "\\#urgent", "\\\\#urgent"),
    ("Slides\n\\#1 priority", "Slides\n\\#1 priority", "", ""),
    // Backslashes that stand before no line of tags are the user's own: shown and stored as they are.
    ("\\", "\\", "\\", "\\"),
    ("Slides\n\\\\", "Slides\n\\\\", "Slides\n\\ #a", "Slides\n\\ #a"),
    // A "#word" line that was in the notes before the tag line is not touched by an edit elsewhere.
    ("Call\n#reference\n#work", "Call\n#reference", "Call first\n#reference", "Call first\n#reference\n#work"),
])
internal func notesFieldHidesAndKeepsTags(notes: String, shown: String, typed: String, stored: String) {
    #expect(ReminderTags.hidingTags(in: notes) == shown)
    #expect(ReminderTags.notes(notes, showing: typed) == stored)
    // The notes field changes no tag, and shows next exactly what was typed.
    #expect(ReminderTags.tags(in: stored) == ReminderTags.tags(in: notes))
    #expect(ReminderTags.hidingTags(in: stored) == typed)
}

@Test(arguments: [
    ("work, #urgent  home", ["work", "urgent", "home"]),
    ("", []),
    ("# ,", []),
])
internal func readsTypedTags(text: String, tags: [String]) {
    #expect(ReminderTags.words(in: text) == tags)
}

/// The backslash that keeps a line from being read as tags is not shown.
@Test
internal func escapedLineReadsAsItsText() {
    let stored = ReminderTags.setting([], in: "#reference\n#work")

    #expect(ReminderTags.tags(in: stored).isEmpty)
    #expect(FormattedNote(stored).blocks.map { String($0.text.characters) } == ["#reference"])
    // Clearing again takes nothing more, and a tag line after it makes the backslash needless.
    #expect(ReminderTags.setting([], in: stored) == stored)
    #expect(ReminderTags.setting(["work"], in: stored) == "#reference\n#work")
}

/// Typed a character at a time, the field shows what was typed and the notes never make a tag; what is stored
/// in the end has a backslash only where the last line would be read as tags.
@Test(arguments: [
    ("", "Rent\n#1 priority", "Rent\n#1 priority"),
    ("", "Rent\n#urgent", "Rent\n\\#urgent"),
    ("", "Rent\n#u", "Rent\n\\#u"),
    ("#home", "Rent\n#urgent", "Rent\n#urgent\n#home"),
])
internal func typingInNotesShowsWhatWasTyped(notes: String, typed: String, stored: String) {
    var current = notes
    for end in typed.indices {
        let text = String(typed[...end])
        current = ReminderTags.notes(current, showing: text)

        #expect(ReminderTags.hidingTags(in: current) == text)
        #expect(ReminderTags.tags(in: current) == ReminderTags.tags(in: notes))
    }
    #expect(current == stored)
}

@Test(arguments: [("Work", "Work"), (" #home  chores ", "home-chores"), ("  ", nil)] as [(String, String?)])
internal func categoryIsOneTag(name: String, tag: String?) {
    #expect(ReminderTags.tag(from: name) == tag)
}

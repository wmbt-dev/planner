import Foundation

/// The tags of a reminder: `#tag` words on the last line of its notes, the first of them its category.
/// EventKit does not give the tags of Apple Reminders, so they are kept in the notes, where they sync with the
/// reminder and stay readable. Links to entries, see `EntryLink`, and blank lines may follow the line: a
/// link is added at the end of the notes.
public enum ReminderTags {
    /// The user defaults key of the lists shown grouped by category: their ids, one on a line.
    public static let groupedListsKey = "reminderListsByCategory"

    /// The tags in `notes`, without their "#", in order; none when the last line holds anything else.
    public static func tags(in notes: String) -> [String] {
        tagLine(in: notes).map { words(in: String($0)) } ?? []
    }

    /// The tags in text as typed: words apart by spaces or commas, with "#" or without, each once.
    public static func words(in text: String) -> [String] {
        var seen: Set<String> = []
        return text.split { $0.isWhitespace || $0 == "," || $0 == "#" }
            .map { String($0) }
            .filter { seen.insert($0).inserted }
    }

    /// A category as one tag: the words of `name` joined by hyphens; `nil` for a name with none.
    public static func tag(from name: String) -> String? {
        let tag = words(in: name).joined(separator: "-")
        return tag.isEmpty ? nil : tag
    }

    /// `notes` with `tags` as their tag line: in place of the one they have, or else as a new last line; no
    /// tags take the line out. Nothing else in the notes is changed.
    public static func setting(_ tags: [String], in notes: String) -> String {
        let line = words(in: tags.joined(separator: " ")).map { "#\($0)" }.joined(separator: " ")
        guard let old = tagLine(in: notes) else {
            // Always on a line of its own making, so that `hidingTags(in:)` gives back the notes as they were.
            return line.isEmpty || notes.isEmpty ? notes + line : notes + "\n" + line
        }
        var changed = notes
        if !line.isEmpty {
            changed.replaceSubrange(old.startIndex..<old.endIndex, with: line)
        } else if old.startIndex > notes.startIndex {
            // With the line break before it.
            changed.removeSubrange(notes.index(before: old.startIndex)..<old.endIndex)
        } else {
            // The first line, with the line break after it.
            let end = old.endIndex == notes.endIndex ? old.endIndex : notes.index(after: old.endIndex)
            changed.removeSubrange(old.startIndex..<end)
        }
        return changed
    }

    /// `notes` as the notes field shows them: without the tag line, which the Tags field shows, and the line
    /// break before it.
    public static func hidingTags(in notes: String) -> String {
        setting([], in: notes)
    }

    /// What to store when the notes field, which shows `hidingTags(in:)` of `notes`, now holds `shown`: that
    /// text with the tags of `notes`, and with those typed as its own last line.
    public static func notes(_ notes: String, showing shown: String) -> String {
        setting(tags(in: notes) + tags(in: shown), in: shown)
    }

    /// The last line of `notes` that is not blank and not a link to an entry, when it is only `#tag` words.
    private static func tagLine(in notes: String) -> Substring? {
        let lines = notes.split(omittingEmptySubsequences: false, whereSeparator: \.isNewline)
        let last = lines.last { line in
            let text = line.trimmingCharacters(in: .whitespaces)
            return !text.isEmpty && text.wholeMatch(of: EntryLink.pattern()) == nil
        }
        guard let last, last.split(whereSeparator: \.isWhitespace).allSatisfy({ word in
            word.first == "#" && word.count > 1 && !word.dropFirst().contains("#")
        }) else {
            return nil
        }
        return last
    }
}

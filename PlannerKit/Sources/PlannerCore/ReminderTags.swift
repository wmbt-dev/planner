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
    /// tags take the line out. Nothing else in the notes is changed, but for one backslash: a `#word` line of
    /// the notes that is last without the tag line is kept as text by one, see `escaped`, and loses it again
    /// when a tag line follows it.
    public static func setting(_ tags: [String], in notes: String) -> String {
        let line = line(of: tags)
        guard let old = tagLine(in: notes) else {
            return line.isEmpty ? notes : appending(line, to: unescaped(notes))
        }
        guard line.isEmpty else {
            var changed = notes
            changed.replaceSubrange(old.startIndex..<old.endIndex, with: line)
            return changed
        }
        return escaped(removing(old, from: notes))
    }

    /// `notes` as the notes field shows them: without the tag line, which the Tags field shows, and the line
    /// break before it; with no tag line, without the backslash that keeps their last line from being one.
    public static func hidingTags(in notes: String) -> String {
        tagLine(in: notes).map { removing($0, from: notes) } ?? unescaped(notes)
    }

    /// What to store when the notes field, which shows `hidingTags(in:)` of `notes`, now holds `shown`: that
    /// text, then the tags of `notes`. The notes field never makes or changes a tag, only the Tags field does.
    /// A `#word` last line of `shown` stays text: before the tag line, or with no tags behind a backslash.
    ///
    /// Worked out from the whole text each time and never from what was stored before, so what is stored is
    /// always what saving `shown` as it stands needs, and `hidingTags(in:)` of it is `shown` again: the field
    /// shows what was typed, and a backslash a half-typed line needed is gone once the line no longer does.
    public static func notes(_ notes: String, showing shown: String) -> String {
        let line = line(of: tags(in: notes))
        return line.isEmpty ? escaped(shown) : appending(line, to: shown)
    }

    private static func line(of tags: [String]) -> String {
        words(in: tags.joined(separator: " ")).map { "#\($0)" }.joined(separator: " ")
    }

    /// Always on a line of its own making, so that `hidingTags(in:)` gives back the notes as they were.
    private static func appending(_ line: String, to notes: String) -> String {
        notes.isEmpty ? line : notes + "\n" + line
    }

    /// `notes` without `line`, one of theirs, and the line break before it, or after it when it is the first.
    private static func removing(_ line: Substring, from notes: String) -> String {
        var rest = notes
        if line.startIndex > notes.startIndex {
            rest.removeSubrange(notes.index(before: line.startIndex)..<line.endIndex)
        } else {
            let end = line.endIndex == notes.endIndex ? line.endIndex : notes.index(after: line.endIndex)
            rest.removeSubrange(line.startIndex..<end)
        }
        return rest
    }

    /// `text` with a backslash before a last line that would be read as tags, so that it stays text; Markdown
    /// shows "\\#word" as "#word". A line that has backslashes there already gets one more, so that
    /// `unescaped` gives back exactly `text`.
    private static func escaped(_ text: String) -> String {
        guard let line = lastLine(in: text), let mark = line.firstIndex(where: { !$0.isWhitespace }),
              isEscaped(line[mark...]) else {
            return text
        }
        var kept = text
        kept.insert("\\", at: mark)
        return kept
    }

    /// `text` without the backslash `escaped` put before its last line.
    private static func unescaped(_ text: String) -> String {
        guard let line = lastLine(in: text), let mark = line.firstIndex(where: { !$0.isWhitespace }),
              line[mark] == "\\", isEscaped(line[mark...]) else {
            return text
        }
        var shown = text
        shown.remove(at: mark)
        return shown
    }

    /// The last line of `notes` that is not blank and not a link to an entry, when it is only `#tag` words.
    private static func tagLine(in notes: String) -> Substring? {
        lastLine(in: notes).flatMap { isTags($0) ? $0 : nil }
    }

    /// The last line of `notes` that is not blank and not a link to an entry.
    private static func lastLine(in notes: String) -> Substring? {
        notes.split(omittingEmptySubsequences: false, whereSeparator: \.isNewline).last { line in
            let text = line.trimmingCharacters(in: .whitespaces)
            return !text.isEmpty && text.wholeMatch(of: EntryLink.pattern()) == nil
        }
    }

    /// Whether `line` is only `#tag` words, and at least one.
    private static func isTags(_ line: Substring) -> Bool {
        let words = line.split(whereSeparator: \.isWhitespace)
        return !words.isEmpty && words.allSatisfy { word in
            word.first == "#" && word.count > 1 && !word.dropFirst().contains("#")
        }
    }

    /// Whether `line` is a line of tags behind any number of backslashes, none included: nothing but
    /// backslashes, or backslashes before other text, is neither.
    private static func isEscaped(_ line: Substring) -> Bool {
        let rest = line.drop { $0 == "\\" }
        return rest.first == "#" && isTags(rest)
    }
}

import Foundation

/// A reminder linked to an event: a line in the event's notes that holds the link to the reminder, see
/// `EntryLink`. Nothing is kept outside the calendar, so the mention syncs with the event and reads as a URL in
/// other calendar apps.
public enum ReminderMention {
    /// What every link to a reminder holds; cheaper to look for than the link.
    private static let marker = "://reminder?id="

    /// How many reminders an event is linked with, in words: "1 reminder", "2 reminders"; `nil` for none.
    public static func label(count: Int) -> String? {
        count > 0 ? "\(count) \(count == 1 ? "reminder" : "reminders")" : nil
    }

    /// The identifiers of the reminders `notes` mention, see `ReminderItem.externalID`: in order, each once,
    /// wherever in the text the link is, see `EntryLink.links`.
    public static func ids(in notes: String) -> [String] {
        // Read for every event of every day on screen, and nearly all notes mention nothing.
        guard notes.localizedCaseInsensitiveContains(marker) else {
            return []
        }
        var seen: Set<String> = []
        return EntryLink.links(in: notes).compactMap { link in
            guard case .reminder(let id) = link, seen.insert(id).inserted else {
                return nil
            }
            return id
        }
    }

    /// How many of the reminders `ids` name are not among the rows of `sections`: completed ones while they
    /// are not shown, deleted ones, and those of a list that is left out.
    public static func missing(_ ids: [String], from sections: [ReminderSection]) -> Int {
        let shown = Set(sections.flatMap(\.rows).map(\.item.externalID))
        return ids.count { !shown.contains($0) }
    }

    /// `notes` with a line at the end that mentions the reminder `id`; as they are when they mention it already.
    public static func adding(_ id: String, to notes: String) -> String {
        guard !ids(in: notes).contains(id), let line = EntryLink.reminder(id).url?.absoluteString else {
            return notes
        }
        return notes.isEmpty || notes.hasSuffix("\n") ? notes + line : notes + "\n" + line
    }

    /// `notes` as the details show them: without the lines that only mention a reminder, which are shown as
    /// the reminders instead. The source is not changed.
    /// shortcut: a mention inside HTML or running text stays as its URL, hide it there if accounts rewrite the line.
    public static func hidingMentions(in notes: String) -> String {
        var shown = notes.split(separator: "\n", omittingEmptySubsequences: false)
            .filter { line in
                let word = line.trimmingCharacters(in: .whitespaces)
                return word.wholeMatch(of: EntryLink.pattern()) == nil || ids(in: word).isEmpty
            }
            .joined(separator: "\n")
        // The blank line that set the mentions apart goes with them.
        while shown.last?.isWhitespace == true {
            shown.removeLast()
        }
        return shown
    }
}

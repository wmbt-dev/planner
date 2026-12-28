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

    /// The identifiers of the reminders `notes` mention, see `ReminderItem.externalID`: in order, each once.
    /// Anywhere in the text, not only on a line of its own: an account that keeps notes as HTML wraps the line
    /// in tags, or turns it into an anchor that names the link twice.
    public static func ids(in notes: String) -> [String] {
        // Read for every event of every day on screen, and nearly all notes mention nothing.
        guard notes.contains(marker) else {
            return []
        }
        var seen: Set<String> = []
        return notes.matches(of: link()).compactMap { match in
            guard let url = URL(string: String(match.output)), case .reminder(let id) = EntryLink(url),
                  seen.insert(id).inserted else {
                return nil
            }
            return id
        }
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
            .filter { $0.trimmingCharacters(in: .whitespaces).wholeMatch(of: link()) == nil }
            .joined(separator: "\n")
        // The blank line that set the mentions apart goes with them.
        while shown.last?.isWhitespace == true {
            shown.removeLast()
        }
        return shown
    }

    /// A link to a reminder in either app's scheme. Made on every call: a regular expression is not Sendable.
    private static func link() -> Regex<Substring> {
        #/planner(?:-dev)?://reminder\?id=[^\s<>"']+/#
    }
}

import Foundation

/// A reminder list written as Markdown, for the clipboard.
public enum ReminderMarkdown {
    /// What Markdown reads as markup in the middle of a line.
    private static let markup: Set<Character> = ["\\", "`", "*", "_", "[", "]", "<", "#", "~"]

    /// What starts a list, a quote, a table or a heading's underline at the start of a line.
    private static let lineMarkup: Set<Character> = ["-", "+", ">", "=", "|"]

    /// A heading with `listName`, then a task item for each of `reminders` in their order, ticked when it is
    /// completed. Titles are escaped, so that they read as plain text. A reminder whose id is in `details` has
    /// under its item, as a list of its own, what it has of: when it is due, its URL, its notes.
    public static func text(
        listName: String,
        reminders: [ReminderItem],
        details: [String: ReminderDraft] = [:],
        locale: Locale = .current,
        timeZone: TimeZone = .current
    ) -> String {
        let items = reminders.flatMap { reminder in
            ["- [\(reminder.isCompleted ? "x" : " ")] \(escaped(reminder.title))"]
                + (details[reminder.id].map { detailLines(of: $0, locale: locale, timeZone: timeZone) } ?? [])
        }
        return (["## \(escaped(listName))"] + (items.isEmpty ? [] : [""] + items)).joined(separator: "\n")
    }

    private static func detailLines(of reminder: ReminderDraft, locale: Locale, timeZone: TimeZone) -> [String] {
        let style = Date.FormatStyle(
            date: .abbreviated,
            time: reminder.dueTime == nil ? .omitted : .shortened,
            locale: locale,
            timeZone: timeZone
        )
        // Of a saved reminder the time is the same moment as the day.
        let due = (reminder.dueTime ?? reminder.dueDay).map { "Due: \($0.formatted(style))" }
        // In angle brackets it is a link as it stands, whatever it holds.
        let url = reminder.url.map { "URL: <\($0.absoluteString)>" }
        // As written, not as shown: reading them as Markdown would drop the numbers and dashes of their lines.
        // Lines after the first stay inside the item.
        let notes = reminder.notes
            .split(whereSeparator: \.isNewline)
            .map(noteLine)
            .filter { !$0.isEmpty }
            .joined(separator: "\n    ")
        return [due, url, notes.isEmpty ? nil : "Notes: \(notes)"].compactMap(\.self).map { "  - \($0)" }
    }

    /// A line of the notes, escaped also where it would start a list, a quote or a table.
    private static func noteLine(_ line: Substring) -> String {
        let text = escaped(line.trimmingCharacters(in: .whitespaces))
        if let first = text.first, lineMarkup.contains(first) {
            return "\\" + text
        }
        return text.replacing(/^(\d+)([.)])/) { "\($0.output.1)\\\($0.output.2)" }
    }

    /// `text` on one line, with a backslash before what Markdown would read as markup: an ampersand only where it
    /// starts an entity, as in "R&amp;D", so that "A & B" stays as it is.
    private static func escaped(_ text: String) -> String {
        text.reduce(into: "") { result, character in
            if character.isNewline {
                result.append(" ")
            } else {
                if markup.contains(character) {
                    result.append("\\")
                }
                result.append(character)
            }
        }
        .replacing(/&([A-Za-z][A-Za-z0-9]*;)/) { "\\&\($0.output.1)" }
    }
}

/// A reminder list written as Markdown, for the clipboard.
public enum ReminderMarkdown {
    /// What Markdown reads as markup in the middle of a line.
    private static let markup: Set<Character> = ["\\", "`", "*", "_", "[", "]", "<", "#", "~"]

    /// A heading with `listName`, then a task item for each of `reminders` in their order, ticked when it is
    /// completed. Titles are escaped, so that they read as plain text.
    public static func text(listName: String, reminders: [ReminderItem]) -> String {
        let items = reminders.map { "- [\($0.isCompleted ? "x" : " ")] \(escaped($0.title))" }
        return (["## \(escaped(listName))"] + (items.isEmpty ? [] : [""] + items)).joined(separator: "\n")
    }

    /// `text` on one line, with a backslash before what Markdown would read as markup.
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
    }
}

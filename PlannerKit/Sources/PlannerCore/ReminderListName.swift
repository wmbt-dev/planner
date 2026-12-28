import Foundation

/// The name of a reminder list as Reminders keeps it, which can start with an emoji that the app shows as the
/// list's symbol. Reminders has no other place for an icon that other apps can read, and the name is on every
/// device.
public enum ReminderListName {
    /// The emoji a name starts with, if any, and the name without it. A name that is only an emoji keeps it as
    /// its title.
    public static func parts(of name: String) -> (emoji: String?, title: String) {
        guard let first = name.first, isEmoji(first) else {
            return (nil, name)
        }
        let rest = name.dropFirst().trimmingCharacters(in: .whitespaces)
        return rest.isEmpty ? (nil, name) : (String(first), rest)
    }

    /// The name to save for `title` with `symbol`: an emoji goes in front of it, anything else, the name of an
    /// SF Symbol or nothing, leaves the title as it is.
    public static func name(title: String, symbol: String?) -> String {
        guard let symbol, let first = symbol.first, isEmoji(first) else {
            return title
        }
        return "\(symbol) \(title)"
    }

    /// `symbol` when the app keeps it itself, which is the name of an SF Symbol; `nil` for an emoji, which
    /// goes into the name of the list.
    public static func appSymbol(_ symbol: String?) -> String? {
        symbol.flatMap { $0.first.map(isEmoji) == true ? nil : $0 }
    }

    /// Whether `character` is drawn as an emoji: digits and the like count only with their emoji form.
    public static func isEmoji(_ character: Character) -> Bool {
        let scalars = character.unicodeScalars
        guard let first = scalars.first, first.properties.isEmoji else {
            return false
        }
        return first.properties.isEmojiPresentation || scalars.count > 1
    }
}

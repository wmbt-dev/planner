import Foundation

/// What the language model answers for a line of text; the keys are those of `TextEntryPrompt.schema`.
internal struct TextEntryAnswer: Decodable {
    /// The whole answer: an entry for each thing the text asks for.
    internal struct List: Decodable {
        internal let entries: [TextEntryAnswer]
    }

    /// "event" or "reminder".
    internal let kind: String
    internal let title: String
    /// Local time as `TextEntryPrompt.dateStyle` writes it, or `nil` when the text names no date.
    internal let start: String?
    internal let end: String?
    internal let durationMinutes: Int?
    internal let isAllDay: Bool
    /// A name the user gave to a calendar or list, or `nil` for the default one.
    internal let calendar: String?
    // An event takes these two; a reminder has no place, and its repeat is left to the editor.
    internal let location: String?
    internal let repeats: String
}

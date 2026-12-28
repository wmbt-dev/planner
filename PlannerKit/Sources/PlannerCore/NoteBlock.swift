import Foundation

/// One block of a formatted note: a paragraph, a heading, a list item and so on, with its inline text.
public struct NoteBlock: Sendable, Hashable {
    /// What a block is.
    public enum Kind: Sendable, Hashable {
        /// An item of a bullet list.
        case bullet
        /// Preformatted text, shown as written.
        case code
        /// A heading of level 1 to 6.
        case heading(level: Int)
        /// An item of a numbered list, with its number.
        case numbered(Int)
        /// Running text.
        case paragraph
        /// Quoted text.
        case quote
        /// A Markdown task item, ticked or not. Display only.
        case task(isDone: Bool)
    }

    /// What the block is.
    public let kind: Kind
    /// How deep the block sits in nested lists, from 0.
    public let indent: Int
    /// The text, with Foundation's inline intents and links, and `NoteUnderline`.
    public let text: AttributedString

    /// Makes a block.
    public init(kind: Kind, indent: Int, text: AttributedString) {
        self.kind = kind
        self.indent = indent
        self.text = text
    }
}

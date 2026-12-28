import Foundation

/// The notes of an event or a reminder, read for display: Markdown as the owner writes it, or the HTML that
/// Google and Exchange send. Reading loads nothing and never changes the source.
public struct FormattedNote: Sendable, Hashable {
    /// What a link may open. A link of any other scheme stays as its text.
    private static let schemes: Set = ["http", "https", "mailto"]
    /// Made once: making one costs as much as a search.
    private static let detector = try? NSDataDetector(
        types: NSTextCheckingResult.CheckingType.link.rawValue
    )

    /// The blocks, top to bottom.
    public let blocks: [NoteBlock]

    /// Reads `source` as HTML when it holds a tag calendars send, and as Markdown otherwise.
    public init(_ source: String) {
        let read = Self.isHTML(source) ? HTMLNoteReader.blocks(of: source) : MarkdownNoteReader.blocks(of: source)
        blocks = read.map { block in
            let text = block.kind == .code ? block.text : Self.linked(block.text)
            return NoteBlock(kind: block.kind, indent: block.indent, text: text)
        }
    }

    /// Whether `source` holds a tag of the HTML that calendars send. A bare "<", as in "a < b" or
    /// "<sam@acme.com>", is not one.
    private static func isHTML(_ source: String) -> Bool {
        // Attributes must read as attributes: "a<b && c>d" is not a bold tag.
        let tag = #/
            </?(?:p|br|b|strong|i|em|u|a|ul|ol|li|h[1-6]|blockquote|pre|code|div|span|html|body|table|font)
            (?:\s+[\w:-]+(?:\s*=\s*(?:"[^"]*"|'[^']*'|[^\s"'<>]+))?)*
            \s*/?>
            /#
        return source.contains(tag.ignoresCase())
    }

    /// Drops links that are not safe to open, and links the bare web and mail addresses.
    private static func linked(_ original: AttributedString) -> AttributedString {
        var text = original
        for run in original.runs where run.link.map(isAllowed) == false {
            text[run.range].link = nil
        }
        let plain = String(text.characters)
        // Every web or mail address has a dot; most notes are skipped by that.
        guard plain.contains("."), let detector else {
            return text
        }
        for match in detector.matches(in: plain, range: NSRange(plain.startIndex..., in: plain)) {
            guard let url = match.url, isAllowed(url), let range = Range(match.range, in: plain) else {
                continue
            }
            let offset = plain.distance(from: plain.startIndex, to: range.lowerBound)
            let start = text.index(text.startIndex, offsetByCharacters: offset)
            let end = text.index(start, offsetByCharacters: plain[range].count)
            if !text[start..<end].runs.contains(where: { $0.link != nil }) {
                text[start..<end].link = url
            }
        }
        return text
    }

    private static func isAllowed(_ link: URL) -> Bool {
        schemes.contains(link.scheme?.lowercased() ?? "")
    }
}

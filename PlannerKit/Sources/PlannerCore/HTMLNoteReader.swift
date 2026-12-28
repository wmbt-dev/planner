import Foundation

/// Reads the common subset of HTML that Google and Exchange put in event descriptions into note blocks.
/// Tags outside the subset are dropped and their text kept; scripts, styles and the head go whole.
internal struct HTMLNoteReader {
    private static let blockTags: Set = [
        "p", "div", "li", "ul", "ol", "blockquote", "pre", "table", "tr", "hr", "body", "html",
        "h1", "h2", "h3", "h4", "h5", "h6",
    ]
    private static let hexRadix = 16
    private static let droppedTags: Set = ["script", "style", "head", "title"]
    private static let underlineTags: Set = ["u", "ins"]
    private static let intents: [String: InlinePresentationIntent] = [
        "b": .stronglyEmphasized, "strong": .stronglyEmphasized,
        "i": .emphasized, "em": .emphasized,
        "s": .strikethrough, "strike": .strikethrough, "del": .strikethrough,
        "code": .code, "tt": .code,
    ]
    private static let entities = [
        "amp": "&", "lt": "<", "gt": ">", "quot": "\"", "apos": "'", "nbsp": "\u{A0}",
        "ndash": "–", "mdash": "—", "hellip": "…", "bull": "•", "middot": "·", "copy": "©",
        "lsquo": "‘", "rsquo": "’", "ldquo": "“", "rdquo": "”",
    ]

    /// Whether line breaks in the source are only spacing, as in HTML proper. Google sends text with a few
    /// inline tags and real line breaks; there they are kept.
    private let collapses: Bool
    private var blocks: [NoteBlock] = []
    private var text = AttributedString()
    /// The inline tags the next text is inside of.
    private var open: [String] = []
    private var link: URL?
    /// The lists the next text is inside of: the last number given in a numbered one, nil for bullets.
    private var lists: [Int?] = []
    /// The marker of the list item that has no text yet.
    private var item: NoteBlock.Kind?
    private var heading: Int?
    private var quotes = 0
    private var pres = 0
    /// The dropped element the reader is inside of.
    private var dropping: String?

    internal static func blocks(of source: String) -> [NoteBlock] {
        let structure = /<(?:p|br|div|html|body|li|table|h[1-6]|blockquote)\b/
        var reader = Self(collapses: source.contains(structure.ignoresCase()))
        var rest = source[...]
        while let start = rest.firstIndex(of: "<") {
            reader.add(rest[..<start])
            let tail = rest[start...]
            if let comment = tail.prefixMatch(of: /<!--.*?-->|<![^>]*>/.dotMatchesNewlines()) {
                rest = tail[comment.range.upperBound...]
            } else if let tag = tail.prefixMatch(of: /<(\/?)([a-zA-Z][\w:-]*)(\s[^>]*|\/)?>/) {
                reader.read(tag: tag.2.lowercased(), closes: !tag.1.isEmpty, attributes: tag.3 ?? "")
                rest = tail[tag.range.upperBound...]
            } else {
                // A "<" that opens no tag is text.
                reader.add(tail.prefix(1))
                rest = tail.dropFirst()
            }
        }
        reader.add(rest)
        reader.flush()
        return reader.blocks
    }

    private static func decoded(_ text: String) -> String {
        text.replacing(/&(?:#(\d+)|#[xX]([0-9a-fA-F]+)|([a-zA-Z]+));/) { match in
            let code = match.1.flatMap { UInt32($0) } ?? match.2.flatMap { UInt32($0, radix: hexRadix) }
            if let scalar = code.flatMap(Unicode.Scalar.init) {
                return String(Character(scalar))
            }
            return match.3.flatMap { entities[String($0)] } ?? String(match.0)
        }
    }

    private static func href(in attributes: Substring) -> URL? {
        guard let match = attributes.firstMatch(of: /\bhref\s*=\s*(?:"([^"]*)"|'([^']*)'|([^\s>]+))/.ignoresCase()),
              let address = match.1 ?? match.2 ?? match.3 else {
            return nil
        }
        return URL(string: decoded(String(address)).trimmingCharacters(in: .whitespacesAndNewlines))
    }

    private mutating func read(tag: String, closes: Bool, attributes: Substring) {
        if let dropped = dropping {
            if closes, tag == dropped {
                dropping = nil
            }
        } else if Self.droppedTags.contains(tag) {
            dropping = closes ? nil : tag
        } else if Self.blockTags.contains(tag) {
            flush()
            readBlock(tag: tag, closes: closes)
        } else if tag == "br" {
            text.append(AttributedString("\n"))
        } else if tag == "td" || tag == "th" {
            add(" ")
        } else if tag == "a" {
            link = closes ? nil : Self.href(in: attributes)
        } else if !closes {
            open.append(tag)
        } else if let last = open.lastIndex(of: tag) {
            open.remove(at: last)
        }
    }

    private mutating func readBlock(tag: String, closes: Bool) {
        let step = closes ? -1 : 1
        switch tag {
        case "ul", "ol":
            if !closes {
                lists.append(tag == "ol" ? 0 : nil)
            } else if !lists.isEmpty {
                lists.removeLast()
            }

        case "li":
            item = closes ? nil : nextItem()

        case "blockquote":
            quotes = max(quotes + step, 0)

        case "pre":
            pres = max(pres + step, 0)

        default:
            if tag.hasPrefix("h"), let level = Int(tag.dropFirst()) {
                heading = closes ? nil : level
            }
        }
    }

    private mutating func nextItem() -> NoteBlock.Kind {
        guard let last = lists.indices.last, let number = lists[last] else {
            return .bullet
        }
        lists[last] = number + 1
        return .numbered(number + 1)
    }

    private mutating func add(_ raw: Substring) {
        guard dropping == nil, !raw.isEmpty else {
            return
        }
        var piece = String(raw)
        if collapses, pres == 0 {
            // Before the entities are read, so that a non-breaking space stays one.
            piece = piece.replacing(/\s+/, with: " ")
            if piece.hasPrefix(" "), text.characters.last?.isWhitespace != false {
                piece.removeFirst()
            }
        }
        var run = AttributedString(Self.decoded(piece))
        let intent = InlinePresentationIntent(open.compactMap { Self.intents[$0] })
        if !intent.isEmpty, pres == 0 {
            run.inlinePresentationIntent = intent
        }
        if open.contains(where: Self.underlineTags.contains) {
            run[NoteUnderline.self] = true
        }
        run.link = link
        text.append(run)
    }

    /// Ends the block being read, if it has any text.
    private mutating func flush() {
        defer {
            text = AttributedString()
        }
        // Preformatted text keeps its indentation.
        while let first = text.characters.first, pres == 0 ? first.isWhitespace : first.isNewline {
            text.characters.removeFirst()
        }
        while let last = text.characters.last, last.isWhitespace {
            text.characters.removeLast()
        }
        guard !text.characters.isEmpty else {
            return
        }
        var kind = NoteBlock.Kind.paragraph
        if let heading {
            kind = .heading(level: heading)
        } else if let item {
            kind = item
        } else if pres > 0 {
            kind = .code
        } else if quotes > 0 {
            kind = .quote
        }
        item = nil
        blocks.append(NoteBlock(kind: kind, indent: max(lists.count - 1, 0), text: text))
    }
}

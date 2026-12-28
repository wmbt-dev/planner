import Foundation

/// Reads the blocks of a Markdown note line by line; Foundation reads the inline marks.
///
/// Unlike CommonMark, every line break is kept: notes are short and written by hand, and plain text passes
/// through here too.
internal struct MarkdownNoteReader {
    private struct Draft {
        var kind: NoteBlock.Kind
        var indent = 0
        var lines: [String]
    }

    private var drafts: [Draft] = []
    /// Whether the last draft takes the next line.
    private var isOpen = false
    private var isFenced = false
    /// The leading spaces of the list items the current one is nested in, itself last.
    private var widths: [Int] = []

    internal static func blocks(of source: String) -> [NoteBlock] {
        var reader = Self()
        for line in source.split(omittingEmptySubsequences: false, whereSeparator: \.isNewline) {
            reader.read(String(line))
        }
        return reader.drafts.map { draft in
            let text = draft.lines.joined(separator: "\n")
            return NoteBlock(
                kind: draft.kind,
                indent: draft.indent,
                text: draft.kind == .code ? AttributedString(text) : inline(text)
            )
        }
    }

    private static func inline(_ source: String) -> AttributedString {
        // Foundation reads "a<b && c>d" as a bold tag, so every "<" outside a code span is escaped. One after
        // an unpaired backtick is text too.
        var parts = source.split(separator: "`", omittingEmptySubsequences: false).map { String($0) }
        var isCode = false
        for index in parts.indices {
            if !isCode || index == parts.count - 1 {
                parts[index] = parts[index].replacing("<", with: "\\<")
            }
            isCode.toggle()
        }
        let text = parts.joined(separator: "`")
        let options = AttributedString.MarkdownParsingOptions(
            interpretedSyntax: .inlineOnlyPreservingWhitespace,
            failurePolicy: .returnPartiallyParsedIfPossible
        )
        return (try? AttributedString(markdown: text, options: options)) ?? AttributedString(text)
    }

    private mutating func read(_ line: String) {
        let trimmed = line.trimmingCharacters(in: .whitespaces)
        if trimmed.hasPrefix("```") {
            if !isFenced {
                drafts.append(Draft(kind: .code, lines: []))
            }
            isFenced.toggle()
            isOpen = false
        } else if isFenced {
            drafts[drafts.count - 1].lines.append(line)
        } else if trimmed.isEmpty {
            isOpen = false
        } else if !readMarked(line) {
            readText(line, trimmed: trimmed)
        }
    }

    /// A line that starts a heading, a quote or a list item. False for any other line.
    private mutating func readMarked(_ line: String) -> Bool {
        if let heading = line.wholeMatch(of: /\ {0,3}(#{1,6})\s+(.*)/) {
            drafts.append(Draft(kind: .heading(level: heading.1.count), lines: [String(heading.2)]))
            isOpen = false
        } else if let quote = line.wholeMatch(of: /\ {0,3}>\s?(.*)/) {
            if isOpen, drafts.last?.kind == .quote {
                drafts[drafts.count - 1].lines.append(String(quote.1))
            } else {
                drafts.append(Draft(kind: .quote, lines: [String(quote.1)]))
            }
            isOpen = true
        } else if let item = line.wholeMatch(of: /(\s*)(?:[-*+]|(\d{1,9})[.)])\s+(?:\[([\ xX])\]\s+)?(.*)/) {
            var kind = item.2.flatMap { Int($0) }.map(NoteBlock.Kind.numbered) ?? .bullet
            if let tick = item.3 {
                kind = .task(isDone: tick != " ")
            }
            widths.removeAll { $0 > item.1.count }
            if widths.last != item.1.count {
                widths.append(item.1.count)
            }
            drafts.append(Draft(kind: kind, indent: widths.count - 1, lines: [String(item.4)]))
            isOpen = true
            return true
        } else {
            return false
        }
        widths = []
        return true
    }

    /// A line of running text: more of the open paragraph or list item, or a new paragraph.
    private mutating func readText(_ line: String, trimmed: String) {
        let isIndented = line.first?.isWhitespace == true
        switch drafts.last?.kind {
        case .paragraph where isOpen:
            drafts[drafts.count - 1].lines.append(line)

        case .bullet where isOpen && isIndented, .numbered where isOpen && isIndented, .task where isOpen && isIndented:
            drafts[drafts.count - 1].lines.append(trimmed)

        default:
            widths = []
            drafts.append(Draft(kind: .paragraph, lines: [line]))
            isOpen = true
        }
    }
}

import PlannerCore
import SwiftUI

/// A note drawn formatted. Links open on a click, through the system; nothing else is loaded.
internal struct FormattedNoteView: View {
    private static let spacing: CGFloat = 6
    private static let indent: CGFloat = 16
    private static let quoteInset: CGFloat = 8
    private static let barWidth: CGFloat = 2

    internal let note: FormattedNote

    internal var body: some View {
        VStack(alignment: .leading, spacing: Self.spacing) {
            ForEach(Array(note.blocks.enumerated()), id: \.offset) { _, block in
                row(block)
                    .padding(.leading, CGFloat(block.indent) * Self.indent)
            }
        }
    }

    /// The text with the underline that only SwiftUI can state.
    private static func styled(_ original: AttributedString) -> AttributedString {
        var text = original
        for run in original.runs where run[NoteUnderline.self] == true {
            text[run.range].underlineStyle = .single
        }
        return text
    }

    @ViewBuilder
    private func row(_ block: NoteBlock) -> some View {
        let text = Text(Self.styled(block.text))
        switch block.kind {
        case .bullet:
            marked(text) { Text(verbatim: "•") }

        case .numbered(let number):
            marked(text) { Text(verbatim: "\(number).") }

        case .task(let isDone):
            marked(text) {
                Image(systemName: isDone ? "checkmark.square" : "square")
                    .accessibilityLabel(isDone ? "Done" : "Not done")
            }

        case .heading(let level):
            text
                .font(level == 1 ? .title3 : .headline)
                .bold()
                .accessibilityAddTraits(.isHeader)

        case .quote:
            text
                .foregroundStyle(.secondary)
                .padding(.leading, Self.quoteInset)
                .overlay(alignment: .leading) {
                    Rectangle()
                        .fill(.tertiary)
                        .frame(width: Self.barWidth)
                }

        case .code:
            text
                .font(.callout.monospaced())

        case .paragraph:
            text
        }
    }

    private func marked(_ text: Text, @ViewBuilder marker: () -> some View) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: Self.spacing) {
            marker()
                .foregroundStyle(.secondary)
            text
        }
    }
}

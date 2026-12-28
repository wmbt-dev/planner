import PlannerCore
import SwiftUI

/// The entry's title. A ticked reminder looks the same; its checkbox says that it is done.
internal struct EntryTitle: View {
    #if os(macOS)
    private static let font = Font.body
    #else
    private static let font = Font.subheadline
    #endif

    private static let markSpacing = 3.0

    internal let entry: TimelineEntry
    /// The card's strong colour for the title; `nil` keeps the text colour.
    internal var tint: Color?

    internal var body: some View {
        Self.label(of: entry, lines: 1)
            .font(Self.font.weight(.semibold))
            .foregroundStyle(tint.map(AnyShapeStyle.init) ?? AnyShapeStyle(.primary))
    }

    /// The title on at most `lines` lines, after a small crossed-out bell when the entry is muted.
    internal static func label(of entry: TimelineEntry, lines: Int) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: markSpacing) {
            if entry.isMuted {
                Image(systemName: "bell.slash")
                    .imageScale(.small)
                    .accessibilityHidden(true)
            }
            Text(entry.title)
                .lineLimit(lines)
                .accessibilityValue(state(of: entry))
        }
    }

    /// What VoiceOver says after the title.
    private static func state(of entry: TimelineEntry) -> String {
        let states = [
            entry.isHidden ? "Hidden" : nil,
            entry.needsAnswer ? "Invitation, not answered" : nil,
            entry.isMuted ? "Muted" : nil,
        ]
        return states.compactMap(\.self).joined(separator: ", ")
    }
}

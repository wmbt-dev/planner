import PlannerCore
import SwiftUI

/// One timed entry on the rail. Equatable, so a clock tick or a selection redraws only the blocks it changes.
internal struct EntryBlockView: View, Equatable {
    private static let spacing = 6.0
    private static let horizontalPadding = 8.0
    private static let verticalPadding = 4.0
    /// Darker than `.secondary`, which is too faint for small text on a tinted block.
    private static let detailOpacity = 0.65
    private static let barWidth = 3.0

    internal let block: TimelineBlock
    internal let offersJoin: Bool
    internal let isSelected: Bool
    internal let model: DayModel
    internal let drag: TimelineDrag
    @Environment(\.openURL)
    private var openURL

    private var entry: TimelineEntry {
        block.item.entry
    }

    private var detail: Text {
        guard !offersJoin, let service = entry.joinService else {
            return Text(block.item.detail)
        }
        let symbol = Text(Image(systemName: "video.fill")).accessibilityLabel("Video call")
        return Text("\(block.item.detail) · \(symbol) \(service)")
    }

    /// The title is in the card's strong colour, except on the solid colour of the selected entry.
    private var titleTint: Color? {
        isSelected ? nil : block.item.titleTint
    }

    internal var body: some View {
        HStack(alignment: block.isCompact ? .center : .top, spacing: Self.spacing) {
            if entry.kind == .reminder {
                EntryCheckbox(entry: entry, model: model, tint: block.item.tint, isSelected: isSelected)
            }
            text
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: block.isCompact ? .leading : .topLeading)
                .modifier(EntrySelection(entryID: entry.id, isSelected: isSelected, model: model))
            if offersJoin, let service = entry.joinService {
                Button("Join \(service)") {
                    entry.callURL.map { openURL($0) }
                }
                    .buttonStyle(.borderedProminent)
                    .buttonBorderShape(.capsule)
                    .controlSize(block.isCompact ? .mini : .small)
                    .lineLimit(1)
                    .layoutPriority(1)
            }
            EntryDots(colors: block.item.dots)
        }
        .padding(.horizontal, Self.horizontalPadding)
        .padding(.vertical, block.isCompact ? 0 : Self.verticalPadding)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .overlay(alignment: .leading) {
            block.item.tint.frame(width: Self.barWidth)
        }
        .modifier(EntrySurface(item: block.item, isSelected: isSelected))
        .modifier(EntryActions(entry: entry, hiddenTop: block.hiddenTop, model: model, drag: drag))
    }

    @ViewBuilder private var text: some View {
        if block.isCompact {
            // One line: the detail goes when it does not fit whole.
            ViewThatFits(in: .horizontal) {
                HStack(alignment: .firstTextBaseline, spacing: Self.spacing) {
                    EntryTitle(entry: entry, tint: titleTint)
                    styledDetail
                }
                EntryTitle(entry: entry, tint: titleTint)
                    .accessibilityLabel(Text("\(entry.title), \(detail)"))
            }
        } else {
            VStack(alignment: .leading, spacing: 1) {
                EntryTitle(entry: entry, tint: titleTint)
                styledDetail
            }
        }
    }

    private var styledDetail: some View {
        detail
            .font(.caption2)
            .foregroundStyle(.primary.opacity(Self.detailOpacity))
    }

    nonisolated internal static func == (lhs: Self, rhs: Self) -> Bool {
        lhs.block == rhs.block
            && lhs.offersJoin == rhs.offersJoin
            && lhs.isSelected == rhs.isSelected
            && lhs.model === rhs.model
    }
}

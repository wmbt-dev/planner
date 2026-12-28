import PlannerCore
import SwiftUI

/// One timed entry on the agenda rail: title, time and place, Join when its call is near.
internal struct AgendaRailCard: View {
    private static let spacing = 6.0
    private static let horizontalPadding = 10.0
    private static let verticalPadding = 7.0
    /// Darker than `.secondary`, which is too faint for small text on a tinted card.
    private static let detailOpacity = 0.65

    /// Seconds that are worth a point of height: two points a minute.
    private static let secondsPerPoint = 30.0
    /// The height of the longest stretch that still grows a card: two hours of it.
    private static let tallest = 240.0

    internal let item: TimelineItem
    internal let offersJoin: Bool
    internal let isSelected: Bool
    internal let model: DayModel
    internal let drag: TimelineDrag
    @Environment(\.openURL)
    private var openURL

    private var entry: TimelineEntry {
        item.entry
    }

    private var detail: Text {
        guard !offersJoin, let service = entry.joinService else {
            return Text(item.detail)
        }
        let symbol = Text(Image(systemName: "video.fill")).accessibilityLabel("Video call")
        return Text("\(item.detail) · \(symbol) \(service)")
    }

    internal var body: some View {
        HStack(alignment: .top, spacing: Self.spacing) {
            if entry.kind == .reminder {
                EntryCheckbox(entry: entry, model: model, tint: item.tint, isSelected: isSelected)
            }
            VStack(alignment: .leading, spacing: Self.spacing) {
                VStack(alignment: .leading, spacing: 1) {
                    EntryTitle(entry: entry, tint: isSelected ? nil : item.titleTint)
                    detail
                        .font(.caption)
                        .foregroundStyle(.primary.opacity(Self.detailOpacity))
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .modifier(EntrySelection(entryID: entry.id, isSelected: isSelected, model: model))
                if offersJoin, let service = entry.joinService {
                    Button("Join \(service)") {
                        entry.callURL.map { openURL($0) }
                    }
                    .buttonStyle(.borderedProminent)
                    .buttonBorderShape(.capsule)
                    .controlSize(.small)
                }
            }
            EntryDots(colors: item.dots)
        }
        .padding(.horizontal, Self.horizontalPadding)
        .padding(.vertical, Self.verticalPadding)
        // As tall as the entry is long, and never less than its words.
        .frame(minHeight: Self.height(of: entry.interval?.duration ?? 0), alignment: .top)
        .modifier(EntrySurface(item: item, isSelected: isSelected))
        // shortcut: the card can be picked up but the rail takes no drop, add a drop target when it reschedules.
        .modifier(EntryActions(entry: entry, hiddenTop: nil, model: model, drag: drag))
    }

    /// The height on the rail of a stretch of `seconds`, an entry or the way to one.
    internal static func height(of seconds: TimeInterval) -> Double {
        min(seconds / secondsPerPoint, tallest)
    }
}

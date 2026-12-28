import PlannerCore
import SwiftUI

/// Untimed entries above the rail: all-day events and reminders without a time.
internal struct TimelineStrip: View {
    private static let spacing = 4.0
    private static let verticalPadding = 8.0
    private static let labelGap = 8.0
    /// Lines the label up with the text of the first row of chips.
    private static let labelTop = 13.0
    /// Between the chips of neighbouring days.
    private static let columnGap = 2.0
    /// Columns a single scrolling day has: itself and the next one coming in.
    private static let dayAndNext = 2
    /// How much of the next row shows under the last one.
    private static let peek = 0.3
    /// The user's choice of how many rows of entries show; a busier strip scrolls.
    internal static let rowsKey = "allDayRows"
    internal static let defaultRows = 3
    internal static let rowsRange = 1...6

    /// The entries of each day on screen, one column per day under its column of the rail.
    internal let columns: [[TimelineItem]]
    internal let model: DayModel
    internal let drag: TimelineDrag
    /// Width of the hour-label column of the rail below.
    internal let labelWidth: Double
    /// The space the rail below leaves at its trailing edge, so the columns of both line up.
    internal let trailingPadding: Double
    /// Where the sideways scroll of the grid below is; `nil` for a single day that does not scroll.
    internal var place: TimeScrollPlace?

    /// How tall a chip is, its checkbox included: about a third of an hour of the grid.
    @ScaledMetric(relativeTo: .subheadline)
    private var chipHeight = 26.0
    @AppStorage(Self.rowsKey)
    private var rows = Self.defaultRows

    /// The rows chosen and the top of the next one, which says that there is more to scroll to.
    private var maxHeight: Double {
        Self.verticalPadding + Double(rows) * (chipHeight + Self.spacing) + chipHeight * Self.peek
    }

    internal var body: some View {
        VStack(spacing: 0) {
            HStack(alignment: .top, spacing: Self.labelGap) {
                Text("all-day")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .fixedSize()
                    .frame(width: labelWidth - Self.labelGap, alignment: .trailing)
                    .padding(.top, Self.labelTop)
                ScrollView {
                    chips
                        .padding(.vertical, Self.verticalPadding)
                }
                // Outside the scroll, so the chips of a day that scrolls off are cut at the edge of the grid.
                .padding(.trailing, trailingPadding)
                .scrollBounceBehavior(.basedOnSize)
                .frame(maxHeight: maxHeight)
                // Only as tall as the chips need.
                .fixedSize(horizontal: false, vertical: true)
                // A scroll view draws under the bar above it: scrolled chips would show behind the date.
                .clipped()
            }
            Divider()
        }
    }

    @ViewBuilder private var chips: some View {
        if let place {
            // Columns as wide as the grid's, shifted as far as its sideways scroll is.
            placed(width: place.width)
                .offset(x: -place.shift)
                // From zero: the fixed widths must not become the least width of the window.
                .frame(minWidth: 0, maxWidth: .infinity, alignment: .leading)
        } else {
            flow(columns.first ?? [])
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    @ViewBuilder
    private func placed(width: Double) -> some View {
        // The last day is off screen until the scroll moves: at rest its chips must not make the strip taller.
        let shown = place?.shift == 0 ? Array(columns.dropLast()) : columns
        if shown.count > Self.dayAndNext {
            // Several days: a chip is as wide as the days it covers, so a long event is one bar and not a chip a day.
            StripSpansLayout(columnCount: shown.count, spacing: Self.spacing, columnGap: Self.columnGap) {
                ForEach(stripSpans(shown.map { $0.map(\.id) })) { span in
                    if let item = shown[span.column].first(where: { $0.id == span.entryID }) {
                        chip(item, fillsWidth: true)
                            .layoutValue(key: StripSpansLayout.Span.self, value: span)
                    }
                }
            }
            .frame(width: width * Double(shown.count))
        } else {
            // One day, and the next while it scrolls in.
            HStack(alignment: .top, spacing: 0) {
                ForEach(Array(shown.enumerated()), id: \.offset) { _, items in
                    flow(items)
                        .frame(width: width, alignment: .leading)
                }
            }
        }
    }

    private func flow(_ items: [TimelineItem]) -> some View {
        FlowLayout(spacing: Self.spacing) {
            ForEach(items) { item in
                chip(item, fillsWidth: false)
            }
        }
    }

    private func chip(_ item: TimelineItem, fillsWidth: Bool) -> some View {
        EntryChip(
            item: item,
            isSelected: item.id == model.selectedEntryID,
            model: model,
            drag: drag,
            fillsWidth: fillsWidth
        )
    }
}

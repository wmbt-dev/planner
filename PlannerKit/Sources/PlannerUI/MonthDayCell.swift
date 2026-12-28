import SwiftUI

/// One day of the month grid: its number, with the month on its first day, as many entries as fit
/// and "+N more" for the rest.
/// A click on the number, on "more" or on empty space opens the day.
internal struct MonthDayCell: View, @MainActor Equatable {
    private static let spacing = 2.0
    private static let padding = 4.0

    internal let date: Date
    internal let items: [TimelineItem]
    internal let model: DayModel
    internal let drag: TimelineDrag

    @Environment(\.calendar)
    private var calendar
    /// The height of an `EntryChip`: its content and its padding above and below.
    @ScaledMetric(relativeTo: .subheadline)
    private var rowHeight = 30.0
    /// The height under the day's number; nothing until the cell is laid out, so the grid shows before its entries.
    @State private var roomHeight = 0.0

    /// How many entries show. Counted from the room, not tried out: laying out every count to see which fits
    /// built each chip many times over, which held up the whole grid.
    private var shownCount: Int {
        let slots = Int((roomHeight + Self.spacing) / (rowHeight + Self.spacing))
        // The last slot goes to "+N more" when not all fit.
        return items.count <= slots ? items.count : max(slots - 1, 0)
    }

    internal var body: some View {
        let isToday = calendar.isDateInToday(date)
        let startsMonth = calendar.component(.day, from: date) == 1
        VStack(alignment: .leading, spacing: Self.spacing) {
            Button(action: open) {
                Text(date, format: startsMonth ? .dateTime.day().month(.abbreviated) : .dateTime.day())
                    .lineLimit(1)
                    .font(.callout)
                    .fontWeight(isToday ? .bold : .regular)
                    .foregroundStyle(isToday ? AnyShapeStyle(.tint) : AnyShapeStyle(.primary))
            }
            .buttonStyle(.plain)
            .accessibilityLabel(
                (isToday ? "Today, " : "") + date.formatted(.dateTime.weekday(.wide).day().month(.wide))
            )
            Color.clear
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .onGeometryChange(for: Double.self) { $0.size.height } action: { roomHeight = $0 }
                .overlay(alignment: .topLeading) {
                    if roomHeight > 0 {
                        rows(shownCount)
                    }
                }
        }
        .padding(Self.padding)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background {
            Button(action: open) {
                Color.clear
                    .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .focusable(false)
            .accessibilityHidden(true)
        }
        .clipped()
    }

    /// The same day with the same entries draws the same: a load that changed other days leaves this one alone.
    internal static func == (lhs: Self, rhs: Self) -> Bool {
        lhs.date == rhs.date && lhs.items == rhs.items
    }

    private func rows(_ count: Int) -> some View {
        VStack(alignment: .leading, spacing: Self.spacing) {
            ForEach(items.prefix(count)) { item in
                EntryChip(item: item, isSelected: item.id == model.selectedEntryID, model: model, drag: drag)
            }
            if items.count > count {
                Button("+\(items.count - count) more", action: open)
                    .buttonStyle(.plain)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
        }
    }

    private func open() {
        model.open(date, in: .day)
    }
}

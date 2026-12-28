import PlannerCore
import SwiftUI

/// One untimed entry in the strip.
internal struct EntryChip: View {
    private static let spacing = 6.0
    private static let horizontalPadding = 8.0
    private static let verticalPadding = 2.0

    internal let item: TimelineItem
    internal let isSelected: Bool
    internal let model: DayModel
    internal let drag: TimelineDrag
    /// As wide as it is given, not as its text: for a chip in a day's column.
    internal var fillsWidth = false

    /// Chips with and without a checkbox are equally tall.
    @ScaledMetric(relativeTo: .subheadline)
    private var contentHeight = 20.0

    internal var body: some View {
        HStack(spacing: Self.spacing) {
            if item.entry.kind == .reminder {
                EntryCheckbox(entry: item.entry, model: model, tint: item.tint, isSelected: isSelected)
            }
            HStack(spacing: Self.spacing) {
                EntryTitle(entry: item.entry, tint: isSelected ? nil : item.titleTint)
                if item.entry.isOverdue {
                    Text("Overdue")
                        .font(.caption)
                        .lineLimit(1)
                        .foregroundStyle(.red)
                }
            }
            .modifier(EntrySelection(entryID: item.id, isSelected: isSelected, model: model))
            EntryDots(colors: item.dots)
        }
        .frame(maxWidth: fillsWidth ? .infinity : nil, minHeight: contentHeight, alignment: .leading)
        .padding(.horizontal, Self.horizontalPadding)
        .padding(.vertical, Self.verticalPadding)
        .modifier(EntrySurface(item: item, isSelected: isSelected))
        .modifier(EntryActions(entry: item.entry, hiddenTop: nil, model: model, drag: drag))
    }
}

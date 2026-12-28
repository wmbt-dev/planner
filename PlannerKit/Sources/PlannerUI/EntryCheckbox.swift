import PlannerCore
import SwiftUI

/// Ticks or unticks a reminder.
internal struct EntryCheckbox: View {
    private static let hitOutset = -8.0

    internal let entry: TimelineEntry
    internal let model: DayModel
    /// The card's own strong colour, as its bar: a disc in it with a white tick, the other way round when selected.
    internal let tint: Color
    internal let isSelected: Bool

    internal var body: some View {
        Button {
            model.toggleCompleted(entry.id)
        } label: {
            Image(systemName: entry.isCompleted ? "checkmark.circle.fill" : "circle")
                .symbolRenderingMode(.palette)
                // The tick first, then the disc; an unticked ring has one layer only.
                .foregroundStyle(
                    entry.isCompleted == isSelected ? tint : .white,
                    isSelected ? .white : tint
                )
                .fontWeight(.bold)
                .contentShape(Rectangle().inset(by: Self.hitOutset))
                .accessibilityLabel(entry.isCompleted ? "Mark as not completed" : "Mark as completed")
        }
        .buttonStyle(.plain)
    }
}

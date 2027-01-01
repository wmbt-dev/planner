import PlannerCore
import SwiftUI

/// One reminder in the Reminders view, on no card: checkbox in the list's colour, title, due date and priority.
/// A click on its title edits it in place, a click elsewhere shows its details in a popover, a double click in the
/// panel; dragged onto an event, it is linked to it. Swiped, it is completed from the leading edge and edited or
/// deleted from the trailing one: it is a row of a `ReminderList`.
internal struct ReminderRowView: View {
    private static let spacing = 8.0
    private static let horizontalPadding = 8.0
    private static let verticalPadding = 6.0
    private static let cornerRadius = 8.0
    private static let selectedOpacity = 0.1

    internal let row: ReminderSection.Row
    internal let model: DayModel
    @Environment(\.reminderListEdge)
    private var listEdge
    /// How far a swipe has slid the row past the leading edge of the list.
    @State private var slid = 0.0

    private var dueText: String? {
        row.due.map { due in
            let text = due.formatted(date: .abbreviated, time: row.item.due?.hour == nil ? .omitted : .shortened)
            // In words too: colour alone does not reach everyone.
            return row.isOverdue ? "Overdue · \(text)" : text
        }
    }

    internal var body: some View {
        let entry = row.entry
        let tint = model.color(of: entry)
        let isSelected = model.selectedEntryID == entry.id
        HStack(alignment: .firstTextBaseline, spacing: Self.spacing) {
            EntryCheckbox(entry: entry, model: model, tint: tint, isSelected: false)
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 1) {
                    ReminderTitle(row: row, model: model)
                    if let dueText {
                        Text(dueText)
                            .font(.caption)
                            .foregroundStyle(row.isOverdue ? Color.red : Color.secondary)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                if let priority = row.item.priority {
                    Text(priority.marks)
                        .fontWeight(.semibold)
                        .foregroundStyle(tint)
                        .accessibilityLabel("\(priority.title) priority")
                }
            }
            .modifier(EntrySelection(entryID: entry.id, isSelected: isSelected, model: model))
        }
        // A swipe slides the whole row aside by the width of its buttons, which in a narrow panel takes a short
        // title off the screen: the content gives way by as much, so the title stays and truncates.
        .padding(.leading, slid)
        .padding(.horizontal, Self.horizontalPadding)
        .padding(.vertical, Self.verticalPadding)
        .background(
            Color.primary.opacity(isSelected ? Self.selectedOpacity : 0),
            in: .rect(cornerRadius: Self.cornerRadius)
        )
        .onGeometryChange(for: Double.self) { [listEdge] proxy in
            max(0, listEdge - proxy.frame(in: .global).minX)
        } action: { distance in
            slid = distance
        }
        .modifier(ReminderLinkDrag(item: row.item))
        .contextMenu {
            Button("Edit", systemImage: "pencil") { model.edit(entry.id) }
            CopyEntryButtons(entry: entry, model: model)
            // Asks first, as Delete in the details does.
            Button("Delete", systemImage: "trash", role: .destructive) { model.deleting = (entry, false) }
        }
        .swipeActions(edge: .leading, allowsFullSwipe: true) {
            // Symbols only, named for VoiceOver: with their titles the buttons take most of a narrow panel.
            Button { model.toggleCompleted(entry.id) } label: {
                Image(systemName: entry.isCompleted ? "circle" : "checkmark.circle")
                    .accessibilityLabel(entry.isCompleted ? "Uncomplete" : "Complete")
            }
            .tint(tint)
        }
        .swipeActions(edge: .trailing, allowsFullSwipe: false) {
            // Red, but not the destructive role: with it the list takes the row away at once, before the answer
            // to the question Delete asks.
            Button { model.deleting = (entry, false) } label: {
                Image(systemName: "trash")
                    .accessibilityLabel("Delete")
            }
            .tint(.red)
            Button { model.edit(entry.id) } label: {
                Image(systemName: "pencil")
                    .accessibilityLabel("Edit")
            }
        }
    }
}

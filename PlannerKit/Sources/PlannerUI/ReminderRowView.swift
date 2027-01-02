import PlannerCore
import SwiftUI

/// One reminder in the Reminders view, on no card: checkbox in the list's colour, title, due date and priority.
/// A click on its title edits it in place, a click elsewhere shows its details in a popover, a double click in the
/// panel, a click on a tag filters the page by it; dragged onto an event, it is linked to it. Swiped, it is completed
/// from the leading edge and edited or deleted from the trailing one: it is a row of a `ReminderList`.
internal struct ReminderRowView: View {
    private static let spacing = 8.0
    private static let tagSpacing = 4.0
    /// Also how far in the filter pill of `ReminderGroupsView` starts: in the column of the checkboxes.
    internal static let horizontalPadding = 8.0
    private static let verticalPadding = 6.0
    private static let cornerRadius = 8.0
    private static let selectedOpacity = 0.1

    internal let row: ReminderSection.Row
    internal let model: DayModel
    /// The tag the page is filtered by, see `ReminderGroupsView`.
    @Binding internal var tagFilter: String?

    private var dueText: String? {
        row.due.map { due in
            let text = due.formatted(date: .abbreviated, time: row.item.due?.hour == nil ? .omitted : .shortened)
            // In words too: colour alone does not reach everyone.
            return row.isOverdue ? "Overdue · \(text)" : text
        }
    }

    /// The due date, then the tags as pills, on one line.
    @ViewBuilder private var subtitle: some View {
        if dueText != nil || !row.item.tags.isEmpty {
            HStack(spacing: Self.tagSpacing) {
                if let dueText {
                    Text(dueText)
                        .font(.caption)
                        .foregroundStyle(row.isOverdue ? Color.red : Color.secondary)
                        .lineLimit(1)
                        // The pills give way first.
                        .layoutPriority(1)
                        // A click goes through to the selection behind the row.
                        .allowsHitTesting(false)
                }
                ForEach(row.item.tags, id: \.self) { tag in
                    TagPill(tag: tag)
                        .foregroundStyle(tag == tagFilter ? .primary : .secondary)
                        // A tap and no button, as the title: the row still drags from here.
                        .onTapGesture { tagFilter = tag == tagFilter ? nil : tag }
                        .accessibilityAddTraits(.isButton)
                        .accessibilityHint(tag == tagFilter ? "Shows every reminder again" : "Shows only this tag")
                }
            }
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
                    subtitle
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                if let priority = row.item.priority {
                    Text(priority.marks)
                        .fontWeight(.semibold)
                        .foregroundStyle(tint)
                        .accessibilityLabel("\(priority.title) priority")
                        .allowsHitTesting(false)
                }
            }
            // Behind the texts and not around them: a click on the title would otherwise wait for the double
            // click of `EntrySelection` to fail before it edits. A click anywhere else in the row lands here.
            .background {
                Color.clear
                    .accessibilityLabel("Details of \(entry.title)")
                    .modifier(EntrySelection(entryID: entry.id, isSelected: isSelected, model: model))
            }
        }
        .padding(.horizontal, Self.horizontalPadding)
        .padding(.vertical, Self.verticalPadding)
        .background(
            Color.primary.opacity(isSelected ? Self.selectedOpacity : 0),
            in: .rect(cornerRadius: Self.cornerRadius)
        )
        .modifier(ReminderLinkDrag(item: row.item))
        .contextMenu {
            Button("Edit", systemImage: "pencil") { model.edit(entry.id) }
            CopyEntryButtons(entry: entry, model: model)
            // Asks first, as Delete in the details does.
            Button("Delete", systemImage: "trash", role: .destructive) { model.deleting = (entry, false) }
        }
        .swipeActions(edge: .leading, allowsFullSwipe: true) {
            Button(
                entry.isCompleted ? "Uncomplete" : "Complete",
                systemImage: entry.isCompleted ? "circle" : "checkmark.circle"
            ) { model.toggleCompleted(entry.id) }
                .tint(tint)
        }
        .swipeActions(edge: .trailing, allowsFullSwipe: false) {
            // Red, but not the destructive role: with it the list takes the row away at once, before the answer
            // to the question Delete asks.
            Button("Delete", systemImage: "trash") { model.deleting = (entry, false) }
                .tint(.red)
            Button("Edit", systemImage: "pencil") { model.edit(entry.id) }
        }
    }
}

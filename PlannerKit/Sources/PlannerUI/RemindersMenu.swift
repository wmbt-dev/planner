import PlannerCore
import SwiftUI

/// The options of the Reminders view, behind one button at its top right.
internal struct RemindersMenu: View {
    @Bindable internal var model: DayModel
    // shortcut: two layouts side by side for the owner to choose from, drop the loser and this switch.
    @AppStorage("remindersPages")
    private var showsPages = false
    @AppStorage(ReminderSort.defaultsKey)
    private var sort = ReminderSort.due
    @AppStorage(ReminderTags.groupedListsKey)
    private var groupedLists = ""

    /// The list the user is asked to confirm deleting, from this menu or the context menu of a list.
    private var deleting: CalendarInfo? {
        model.calendars.first { $0.id == model.remindersPane.deletingListID }
    }

    /// The list of the page on screen, when it is one that accepts changes.
    private var shownList: CalendarInfo? {
        model.calendars.first { $0.id == shownListID && $0.allowsModifications }
    }

    /// The list of the page on screen.
    private var shownListID: String? {
        guard case .list(let id) = showsPages ? model.remindersPane.scope : model.remindersPane.tileScope else {
            return nil
        }
        return id
    }

    /// Whether the list on screen is grouped by category; each list has its own choice.
    private var isGrouped: Binding<Bool> {
        Binding {
            groupedLists.split(separator: "\n").contains { $0 == shownListID ?? "" }
        } set: { isOn in
            let others = groupedLists.split(separator: "\n").map { String($0) }.filter { $0 != shownListID }
            groupedLists = (others + (isOn ? [shownListID ?? ""] : [])).joined(separator: "\n")
        }
    }

    internal var body: some View {
        Menu("Options", systemImage: "ellipsis.circle") {
            Button("New List", systemImage: "plus") {
                model.remindersPane.editedListID = nil
                model.remindersPane.isNamingList = true
            }
            if let shownList {
                actions(on: shownList)
            }
            Divider()
            Picker("Layout", selection: $showsPages) {
                Text("Tiles").tag(false)
                Text("Pages").tag(true)
            }
            .pickerStyle(.inline)
            Picker("Sort By", selection: $sort) {
                ForEach(ReminderSort.allCases) { sort in
                    Text(sort.title).tag(sort)
                }
            }
            .pickerStyle(.menu)
            if shownListID != nil {
                Toggle("Group by Category", isOn: isGrouped)
            }
            Toggle("Show Completed", isOn: $model.showsCompletedReminders)
        }
        .labelStyle(.iconOnly)
        .menuStyle(.button)
        .buttonStyle(.plain)
        .menuIndicator(.hidden)
        .fixedSize()
        .popover(isPresented: $model.remindersPane.isNamingList) {
            let listID = model.remindersPane.editedListID
            NewListForm(model: model, list: model.calendars.first { $0.id == listID })
                .id(listID)
        }
        .sheet(
            isPresented: Binding { model.remindersPane.categorisedListID != nil } set: { _ in
                model.remindersPane.categorisedListID = nil
            }
        ) {
            CategorySheet(model: model, listID: model.remindersPane.categorisedListID ?? "")
        }
        .confirmationDialog(
            "Delete “\(deleting?.name ?? "")”?",
            isPresented: Binding { deleting != nil } set: { _ in model.remindersPane.deletingListID = nil },
            presenting: deleting
        ) { list in
            Button("Delete List and Its Reminders", role: .destructive) { model.deleteList(list.id) }
        } message: { _ in
            Text("Every reminder in the list is deleted with it, on all your devices. This cannot be undone.")
        }
    }

    @ViewBuilder
    private func actions(on list: CalendarInfo) -> some View {
        Button("Edit List", systemImage: "pencil") {
            model.remindersPane.editedListID = list.id
            model.remindersPane.isNamingList = true
        }
        Button("Delete List", systemImage: "trash", role: .destructive) {
            model.remindersPane.deletingListID = list.id
        }
        Button("Sort into Categories…", systemImage: "tag") {
            model.remindersPane.categorisedListID = list.id
        }
    }
}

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

    /// The list the user is asked to confirm deleting, from this menu or the context menu of a list.
    private var deleting: CalendarInfo? {
        model.calendars.first { $0.id == model.remindersPane.deletingListID }
    }

    /// The list of the page on screen, when it is one that accepts changes.
    private var shownList: CalendarInfo? {
        guard case .list(let id) = showsPages ? model.remindersPane.scope : model.remindersPane.tileScope else {
            return nil
        }
        return model.calendars.first { $0.id == id && $0.allowsModifications }
    }

    internal var body: some View {
        Menu("Options", systemImage: "ellipsis.circle") {
            Button("New List", systemImage: "plus") {
                model.remindersPane.editedListID = nil
                model.remindersPane.isNamingList = true
            }
            if let shownList {
                Button("Edit List", systemImage: "pencil") {
                    model.remindersPane.editedListID = shownList.id
                    model.remindersPane.isNamingList = true
                }
                Button("Delete List", systemImage: "trash", role: .destructive) {
                    model.remindersPane.deletingListID = shownList.id
                }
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
}

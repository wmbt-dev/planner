import PlannerCore
import SwiftUI

/// Lets the tile or row of a reminder list be dragged onto another one to take its place, and gives it a
/// context menu to copy its reminders and to edit or delete the list. Nothing for the pages that are not lists.
internal struct ListReorder: ViewModifier {
    internal let model: DayModel
    internal let scope: ReminderScope
    /// Written by `RemindersMenu`.
    @AppStorage(ReminderSort.defaultsKey)
    private var sort = ReminderSort.due

    internal func body(content: Content) -> some View {
        if case .list(let listID) = scope {
            content
                .draggable(listID)
                .dropDestination(for: String.self) { ids, _ in
                    guard let dragged = ids.first else {
                        return false
                    }
                    model.moveList(dragged, onto: listID)
                    return true
                }
                .contextMenu {
                    Button("Copy Open Reminders", systemImage: "doc.on.doc") {
                        copy(listID, includingCompleted: false)
                    }
                    Button("Copy All Reminders", systemImage: "doc.on.doc.fill") {
                        copy(listID, includingCompleted: true)
                    }
                    Button("Copy All Reminders with Details", systemImage: "doc.plaintext") {
                        copy(listID, includingCompleted: true, withDetails: true)
                    }
                    if model.calendars.contains(where: { $0.id == listID && $0.allowsModifications }) {
                        Divider()
                        Button("Edit List", systemImage: "pencil") {
                            model.remindersPane.editedListID = listID
                            model.remindersPane.isNamingList = true
                        }
                        // `RemindersMenu` asks before anything goes.
                        Button("Delete List", systemImage: "trash", role: .destructive) {
                            model.remindersPane.deletingListID = listID
                        }
                    }
                }
        } else {
            content
        }
    }

    private func copy(_ listID: String, includingCompleted: Bool, withDetails: Bool = false) {
        model.remindersPane.copying?.cancel()
        model.remindersPane.copying = Task {
            let text = await model.markdown(
                ofList: listID,
                includingCompleted: includingCompleted,
                withDetails: withDetails,
                sort: sort
            )
            if let text, !Task.isCancelled {
                CopyEntryButtons.copy(text)
            }
        }
    }
}

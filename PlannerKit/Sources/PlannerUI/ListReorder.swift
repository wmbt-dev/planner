import PlannerCore
import SwiftUI

/// Lets the tile or row of a reminder list be dragged onto another one to take its place, and gives it a
/// context menu to edit or delete the list. Nothing for the pages that are not lists.
internal struct ListReorder: ViewModifier {
    internal let model: DayModel
    internal let scope: ReminderScope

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
                    if model.calendars.contains(where: { $0.id == listID && $0.allowsModifications }) {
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
}

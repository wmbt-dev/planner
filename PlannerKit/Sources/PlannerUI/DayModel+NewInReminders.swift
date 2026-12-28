import CalendarStore
import Foundation
import PlannerCore

extension DayModel {
    /// Shows the Reminders view with the form for a new list open.
    internal func startNewList() {
        remindersPane.isShown = true
        remindersPane.editedListID = nil
        remindersPane.isNamingList = true
    }

    /// Saves a reminder typed into the page `scope` of the Reminders view, in the list of that page or else the
    /// usual one. A failure, as for fixtures, goes to the alert of the main pane.
    internal func addReminder(titled title: String, to scope: ReminderScope) {
        let draft = ReminderDraft(title: title, in: scope, today: .now, calendar: .current)
        Task {
            do {
                try await save(.reminder(await withList(draft)), over: nil, span: .thisEvent)
            } catch {
                remindersPane.saveError = error.localizedDescription
            }
        }
    }

    /// Moves the list `listID`, dragged onto the list `targetID`, to that one's place, and keeps the order.
    internal func moveList(_ listID: String, onto targetID: String) {
        let lists = ReminderListOrder.sorted(calendars.filter(\.isReminderList), by: remindersPane.listOrder)
        remindersPane.listOrder = ReminderListOrder.moving(listID, onto: targetID, in: lists.map(\.id))
        UserDefaults.standard.set(remindersPane.listOrder, forKey: ReminderListOrder.defaultsKey)
    }

    /// Keeps the symbol the app shows for the list `listID`; `nil` for the usual one.
    internal func setSymbol(_ symbolName: String?, ofList listID: String) {
        remindersPane.listSymbols[listID] = symbolName
        UserDefaults.standard.set(remindersPane.listSymbols, forKey: ReminderListDraft.symbolsKey)
    }

    /// Renames and recolours the list `listID` as in `draft`. A failure goes to the alert of the main pane.
    internal func saveList(_ draft: ReminderListDraft, over listID: String) {
        setSymbol(ReminderListName.appSymbol(draft.symbolName), ofList: listID)
        let name = ReminderListName.name(title: draft.trimmedName, symbol: draft.symbolName)
        changeList { store in
            try await store.updateReminderList(listID, name: name, colorHex: draft.colorHex)
        }
    }

    /// Deletes the list `listID` and every reminder in it, and goes back to the first page. A failure goes to
    /// the alert of the main pane.
    internal func deleteList(_ listID: String) {
        changeList { [self] store in
            try await store.deleteReminderList(listID)
            remindersPane.tileScope = nil
            remindersPane.scope = nil
        }
    }

    private func changeList(_ change: @escaping (EventKitStore) async throws -> Void) {
        Task {
            do {
                guard let store, showsRealData else {
                    throw CocoaError(.featureUnsupported)
                }
                try await change(store)
                reload()
            } catch {
                remindersPane.saveError = error.localizedDescription
            }
        }
    }

    /// Creates the list of `draft` in Reminders and shows its page. A failure, as for fixtures, goes to the alert
    /// of the main pane.
    internal func addList(_ draft: ReminderListDraft) {
        Task {
            do {
                guard let store, showsRealData else {
                    throw CocoaError(.featureUnsupported)
                }
                let name = ReminderListName.name(title: draft.trimmedName, symbol: draft.symbolName)
                let listID = try await store.createReminderList(named: name, colorHex: draft.colorHex)
                // A set of the user's shows only its own lists: the new one joins it, or it would not appear.
                if var set = effectiveSet, set.id != CalendarSet.everythingID {
                    set.calendarIDs.insert(listID)
                    save(set)
                }
                setSymbol(ReminderListName.appSymbol(draft.symbolName), ofList: listID)
                remindersPane.tileScope = .list(listID)
                remindersPane.scope = .list(listID)
                reload()
            } catch {
                remindersPane.saveError = error.localizedDescription
            }
        }
    }
}

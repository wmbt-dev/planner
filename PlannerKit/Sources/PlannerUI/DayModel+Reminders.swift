import CalendarStore
import Foundation
import PlannerCore
import SwiftUI

extension DayModel {
    /// The Reminders view: the reminder lists of the set in effect, with their reminders.
    internal var reminderLists: [ReminderSection] {
        let lists = calendars.filter { $0.isReminderList && effectiveSet?.calendarIDs.contains($0.id) != false }
        return reminderSections(
            remindersPane.items,
            lists: ReminderListOrder.sorted(lists, by: remindersPane.listOrder),
            showsCompleted: showsCompletedReminders,
            today: .now,
            calendar: .current,
            ticked: remindersPane.ticked
        )
    }

    /// The row of the Reminders view for a reminder, while the view lists it.
    internal func reminderRow(_ reminderID: String) -> ReminderSection.Row? {
        reminderLists.lazy.flatMap(\.rows).first { $0.id == reminderID }
    }

    /// The list `listID` as Markdown, in the order `sort` shows it, with its completed reminders or without, and
    /// `withDetails` with the due date, URL and notes of each. It only reads: the completed ones and the
    /// details come from Reminders.
    internal func markdown(
        ofList listID: String,
        includingCompleted: Bool,
        withDetails: Bool,
        sort: ReminderSort
    ) async -> String? {
        guard let list = calendars.first(where: { $0.id == listID }) else {
            return nil
        }
        var items = remindersPane.items
        // Read anew: just after Show Completed is switched on, the reminders in hand are still only the open ones.
        if includingCompleted, let store, showsRealData {
            items = await store.allReminders(includingCompleted: true)
        }
        let sections = reminderSections(
            items,
            lists: [list],
            showsCompleted: includingCompleted,
            today: .now,
            calendar: .current
        )
        let groups = reminderGroups(sections, scope: .list(listID), sort: sort, today: .now, calendar: .current)
        let rows = groups.flatMap(\.rows)
        var details: [String: ReminderDraft] = [:]
        for row in rows where withDetails {
            // Not `details(of:)`: for fixtures that one falls back to the day on screen as the due day.
            details[row.id] = ReminderDraft(due: row.item.due)
            if showsRealData, case .reminder(let stored) = await store?.details(of: row.entry)?.draft {
                details[row.id] = stored
            }
        }
        return ReminderMarkdown.text(listName: list.name, reminders: rows.map(\.item), details: details)
    }

    /// The day the details pane names for `entry`: the one on screen, or for one of the Reminders view its due
    /// day, if any.
    internal func detailDay(of entry: TimelineEntry) -> Date? {
        reminderRow(entry.id).map(\.due) ?? day
    }

    /// Reads every reminder for the Reminders view.
    internal func loadReminders() async {
        guard let store, showsRealData else {
            // Fixture ticks live in the items, so a model without a store reads them only once.
            if remindersPane.items.isEmpty || self.store != nil {
                remindersPane.items = Fixtures.reminders(today: .now)
            }
            return
        }
        remindersPane.reads += 1
        let read = remindersPane.reads
        let items = await store.allReminders(includingCompleted: showsCompletedReminders)
        // Not a read that started before the one on screen, as one for another page's Show Completed: its task
        // may not be the view's, and is then not cancelled. One that a newer read has only started after is
        // shown until that one is back, so whoever waits for this read finds its reminders.
        if !Task.isCancelled, read > remindersPane.shownRead {
            remindersPane.shownRead = read
            // One ticked a moment ago is not among the open ones read, and stays until it leaves.
            let staying = remindersPane.items.filter { item in
                item.isCompleted && remindersPane.ticked[item.id] != nil && !items.contains { $0.id == item.id }
            }
            remindersPane.items = items + staying
        }
    }

    /// Ticks or unticks a reminder, on the timeline or in the Reminders view, and saves that to Reminders.
    /// A failed save puts the tick back and says why in an alert.
    public func toggleCompleted(_ entryID: String) {
        // The timeline and the Reminders panel can both show it: the tick goes to each.
        let index = remindersPane.items.firstIndex { $0.id == ReminderItem.id(ofEntryID: entryID) }
        let entry = shownEntries.first { $0.id == entryID }
        guard let wasCompleted = entry?.isCompleted ?? index.map({ remindersPane.items[$0].isCompleted }) else {
            return
        }
        let isCompleted = !wasCompleted
        if let index {
            remindersPane.items[index].isCompleted = isCompleted
        }
        if let entry {
            edits[entryID, default: EntryEdit(of: entry)].isCompleted = isCompleted
        }
        leaveSoon(ReminderItem.id(ofEntryID: entryID), isCompleted: isCompleted)
        // Fixtures are never saved.
        guard let store, showsRealData else {
            return
        }
        remindersPane.saving.insert(entryID)
        Task {
            do {
                try await store.setCompleted(isCompleted, reminderID: ReminderItem.id(ofEntryID: entryID))
            } catch {
                untick(entryID)
                remindersPane.saveError = error.localizedDescription
            }
            remindersPane.saving.remove(entryID)
        }
    }

    /// Gives a reminder of the Reminders view a new title and saves that to Reminders: the title alone, in one
    /// step of the store. A save that fails, as for a reminder that is gone or in a list that takes no changes,
    /// says why in an alert; fixtures stay as they are.
    internal func rename(_ reminderID: String, to title: String) {
        guard let store, showsRealData else {
            return
        }
        Task {
            do {
                try await store.setTitle(title, reminderID: reminderID)
                reload()
            } catch {
                remindersPane.saveError = error.localizedDescription
            }
        }
    }

    /// Drops the ticks and the moves that were saved, once the store has been read again: it is the truth from
    /// then on.
    internal func forgetSaved() {
        forgetSavedMoves()
        let stored = Dictionary(days.values.joined().map { ($0.id, $0.isCompleted) }) { first, _ in first }
        for entryID in edits.keys where !remindersPane.saving.contains(entryID)
            && edits[entryID]?.isCompleted != (stored[entryID] ?? false) {
            edits[entryID]?.isCompleted = stored[entryID] ?? false
        }
    }

    /// Keeps a reminder that was just ticked in its place in the Reminders view and takes it out a moment later,
    /// unless it was unticked or ticked again by then; an unticked one stays. Only the row waits: the save does not.
    private func leaveSoon(_ reminderID: String, isCompleted: Bool) {
        let moment = Date.now
        remindersPane.ticked[reminderID] = isCompleted ? moment : nil
        guard isCompleted else {
            return
        }
        Task {
            try? await Task.sleep(for: .seconds(JustCompleted.delay))
            if remindersPane.ticked[reminderID] == moment {
                withAnimation {
                    remindersPane.ticked[reminderID] = nil
                }
            }
        }
    }

    private func untick(_ entryID: String) {
        remindersPane.ticked[ReminderItem.id(ofEntryID: entryID)] = nil
        edits[entryID]?.isCompleted.toggle()
        if let index = remindersPane.items.firstIndex(where: { $0.id == ReminderItem.id(ofEntryID: entryID) }) {
            remindersPane.items[index].isCompleted.toggle()
        }
    }
}

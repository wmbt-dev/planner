import CalendarStore
import Foundation
import PlannerCore

extension DayModel {
    /// The link to `entry`, or `nil` for one its account has given no identifier yet, and for fixtures.
    internal func link(to entry: TimelineEntry) async -> URL? {
        switch entry.kind {
        case .event:
            return entry.stableID.flatMap { EntryLink.event($0).url }

        case .reminder:
            // Read from Reminders: an entry of the timeline does not carry the account's identifier.
            let item = showsRealData ? await store?.reminder(withID: ReminderItem.id(ofEntryID: entry.id)) : nil
            return item.flatMap { EntryLink.reminder($0.externalID).url }
        }
    }

    /// The reminder a mention names by `ReminderItem.externalID`, open or completed, read from Reminders;
    /// `nil` when it is gone.
    internal func reminder(linkedAs externalID: String) async -> ReminderItem? {
        guard let store, showsRealData else {
            return remindersPane.items.first { $0.externalID == externalID }
        }
        return await store.reminder(linkedAs: externalID)
    }

    /// Links the reminder `link` leads to with an event of the days on screen: adds a mention of it to the event's
    /// notes, see `ReminderMention`, and saves them as the details pane does; the reminder's notes get the link
    /// to the event, so the link leads both ways. An event of a calendar that takes no changes is left alone,
    /// and so is the reminder, and an alert says why. False when `link` is no link to a reminder or
    /// `entryID` no event; fixtures cannot be changed.
    internal func mention(_ link: URL, inEvent entryID: String) -> Bool {
        guard showsRealData, case .reminder(let reminderID) = EntryLink(link),
              let event = shownEntries.first(where: { $0.id == entryID && $0.kind == .event }) else {
            return false
        }
        Task {
            let details = await details(of: event)
            guard case .event(var draft) = details.draft else {
                return
            }
            guard details.isEditable else {
                remindersPane.saveError = "“\(event.title)” is in a calendar that does not accept changes."
                return
            }
            let notes = ReminderMention.adding(reminderID, to: draft.notes)
            // Saved straight after the read, before the reminder is: a second drop meanwhile reads these notes.
            if notes != draft.notes {
                draft.notes = notes
                saveOnClose(.event(draft), over: event, isRepeating: details.isRepeating)
            }
            await mention(event, inReminder: reminderID)
        }
        return true
    }

    /// Adds the link to `event` to the notes of the reminder a mention names, once, and saves them. Skipped
    /// for an event its account has given no identifier yet, a reminder that is gone, and a list that takes no
    /// changes: the event still mentions the reminder.
    private func mention(_ event: TimelineEntry, inReminder externalID: String) async {
        guard let store, let link = event.stableID.map(EntryLink.event),
              let item = await store.reminder(linkedAs: externalID) else {
            return
        }
        let entry = TimelineEntry(id: item.id, title: item.title, kind: .reminder, calendarIDs: [item.calendarID])
        let details = await details(of: entry)
        guard details.isEditable, case .reminder(var draft) = details.draft else {
            return
        }
        let notes = link.added(to: draft.notes)
        guard notes != draft.notes else {
            return
        }
        draft.notes = notes
        do {
            try await store.save(draft, over: entry)
        } catch {
            remindersPane.saveError = error.localizedDescription
        }
    }

    /// Shows the entry `link` names and opens its details: an event on its day, a reminder in the Reminders
    /// view. Nothing happens when the calendar no longer has the entry, or the calendar set on screen leaves it out.
    internal func open(_ link: EntryLink) async {
        guard let store, showsRealData else {
            return
        }
        switch link {
        case .event(let stableID):
            guard let start = await store.start(ofEventLinkedAs: stableID) else {
                return
            }
            show(start)
            // Found among the entries of its day: the copies of one invitation share the id and are one entry.
            await load()
            // Not one the calendar set leaves out: selected unseen, it would open when the set changes.
            if let entry = visible(on: start).first(where: { $0.stableID == stableID }) {
                // In compact width the Reminders view covers the day.
                remindersPane.isShown = false
                edit(entry.id)
            }

        case .reminder(let externalID):
            guard let item = await store.reminder(linkedAs: externalID) else {
                return
            }
            // The Reminders view lists a ticked reminder only with the completed ones on.
            if item.isCompleted, !showsCompletedReminders {
                showsCompletedReminders = true
            }
            remindersPane.isShown = true
            await loadReminders()
            if reminderRow(item.id) != nil {
                edit(item.id)
            }
        }
    }
}

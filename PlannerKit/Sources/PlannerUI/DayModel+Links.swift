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
            // Found among the entries of its day: a merged duplicate is one entry, whichever copy the link names.
            await load()
            if let entry = entries(on: start).first(where: { $0.stableID == stableID }) {
                edit(entry.id)
            }

        case .reminder(let externalID):
            guard let item = await store.reminder(linkedAs: externalID) else {
                return
            }
            // The Reminders view lists a ticked reminder only with the completed ones on.
            if item.isCompleted, !showsCompleted {
                showsCompleted = true
            }
            remindersPane.isShown = true
            await loadReminders()
            edit(item.id)
        }
    }
}

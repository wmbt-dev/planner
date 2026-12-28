import CalendarStore
import Foundation
import PlannerCore

extension DayModel {
    /// Opens the editor for a new event or reminder on the day on screen.
    /// To open it prefilled, set `newEntry` to the draft instead.
    public func startNew(_ kind: TimelineEntry.Kind) {
        switch kind {
        case .event:
            newEntry = .event(EventDraft(day: day, now: .now, calendar: .current))

        case .reminder:
            newEntry = .reminder(ReminderDraft(dueDay: day))
        }
    }

    /// Opens an entry of the days on screen in the details pane, where its fields are edited.
    public func edit(_ entryID: String) {
        selectedEntryID = entryID
        // The panel: a popover needs the entry that was clicked to hang on.
        showsPanel = true
    }

    /// Asks the user to confirm deleting an entry of the days on screen. Nothing is deleted before they do.
    public func delete(_ entryID: String) async {
        guard let entry = shownEntries.first(where: { $0.id == entryID }) ?? reminderRow(entryID)?.entry else {
            return
        }
        deleting = (entry, await details(of: entry).isRepeating)
    }

    /// Everything the details pane shows of `entry`; read-only for fixtures and for an entry the calendar lost.
    internal func details(of entry: TimelineEntry) async -> EntryDetails {
        let found = showsRealData ? await store?.details(of: entry) : nil
        return found ?? EntryDetails(showing: entry, on: day)
    }

    /// The draft in a calendar that accepts new events: its own, else the one picked in the settings, else the
    /// system's default one, else the first. The pick of the calendar set on screen comes before the settings'.
    internal func withCalendar(_ draft: EventDraft) async -> EventDraft {
        var draft = draft
        let choices = newEventCalendars(calendars)
        if !choices.contains(where: { $0.id == draft.calendarID }) {
            let stored = UserDefaults.standard.string(forKey: NewEntryDefault.calendarKey)
            let system = showsRealData ? await store?.defaultEventCalendarID : nil
            draft.calendarID = newEventCalendarID(
                preferred: NewEntryDefault.id(stored: effectiveSet?.newEventCalendarID, in: choices)
                    ?? NewEntryDefault.id(stored: stored, in: choices) ?? system,
                in: choices
            )
        }
        return draft
    }

    /// The draft with a list picked from the lists that accept changes: the one picked in the settings first,
    /// else the system's default one.
    internal func withList(_ draft: ReminderDraft) async -> ReminderDraft {
        var draft = draft
        let stored = UserDefaults.standard.string(forKey: NewEntryDefault.listKey)
        let system = await store?.defaultReminderListID
        let lists = ReminderDraft.lists(in: calendars)
        let picked = NewEntryDefault.id(stored: effectiveSet?.newReminderListID, in: lists)
            ?? NewEntryDefault.id(stored: stored, in: lists)
        draft.pickList(from: calendars, systemDefaultID: picked ?? system)
        return draft
    }

    /// Saves a new entry, or with `entry` the changes to that one, and reloads. Fixtures cannot be changed.
    internal func save(
        _ draft: EntryDraft,
        over entry: TimelineEntry?,
        span: EntryDetails.Span
    ) async throws {
        guard let store, showsRealData else {
            throw CocoaError(.featureUnsupported)
        }
        switch draft {
        case .event(let event):
            try await store.save(event, over: entry, span: span)

        case .reminder(let reminder):
            try await store.save(reminder, over: entry)
        }
        // The store's change notification also reloads; this does not depend on it.
        reload()
    }

    /// Saves what the details pane held when it closed. For a repeating event the user is first asked how much
    /// of the series; a save that fails says why in an alert.
    internal func saveOnClose(_ draft: EntryDraft, over entry: TimelineEntry, isRepeating: Bool) {
        if isRepeating, entry.kind == .event {
            savingSeries = (draft, entry)
        } else {
            commit(draft, over: entry, span: .thisEvent)
        }
    }

    /// Entries of other days that a drag moved to `day` and whose save has not come back yet. They are found
    /// by their edit, not kept among the day's entries, so a read of the calendar in between does not lose them.
    internal func movedIn(to day: DateInterval) -> [TimelineEntry] {
        let moved = edits.filter { $0.value.interval.map { day.contains($0.start) } ?? false }
        guard !moved.isEmpty else {
            return []
        }
        let here = Set((days[day.start] ?? []).map(\.id))
        return moved.keys.filter { !here.contains($0) }.compactMap { id in
            days.values.joined().first { $0.id == id }
        }
    }

    /// Drops where the saved moves put their entries, once the store has been read again: it is the truth from
    /// then on. An entry that is later moved back gets its old id again, and a move kept under that id would
    /// put it where it no longer is.
    internal func forgetSavedMoves() {
        for entryID in savedMoves {
            edits[entryID]?.interval = nil
        }
        savedMoves = []
    }

    /// Makes an entry all-day on `day`, or moves an all-day one there. Saved as a move is; it shows there once
    /// the calendar has it. Fixtures stay where they are.
    internal func moveToAllDay(_ entryID: String, on day: Date) {
        guard showsRealData, let entry = shownEntries.first(where: { $0.id == entryID }) else {
            return
        }
        Task {
            let details = await details(of: entry)
            let moved = allDayDraft(details.draft, on: day, calendar: .current)
            // Dropped where it is.
            guard moved != details.draft else {
                return
            }
            guard details.isEditable else {
                remindersPane.saveError = "“\(entry.title)” is in a calendar that does not accept changes."
                return
            }
            // An earlier drag on the grid left its time on the entry, which would keep it there over what is read.
            edits[entry.id]?.interval = nil
            saveOnClose(moved, over: entry, isRepeating: details.isRepeating)
        }
    }

    /// Gives an event a new start or end. Shows at once and is then saved, as a move is.
    internal func resize(_ entry: TimelineEntry, to interval: DateInterval) {
        edits[entry.id, default: EntryEdit(of: entry)].interval = interval
        Task { await saveMove(of: entry, to: interval) }
    }

    /// Saves a move on the timeline to the calendar. An entry of a calendar that takes no changes goes back to
    /// where it was; a repeating event first asks how much of the series. Fixtures only move on screen.
    internal func saveMove(of entry: TimelineEntry, to interval: DateInterval) async {
        guard showsRealData else {
            return
        }
        let details = await details(of: entry)
        guard details.isEditable else {
            edits[entry.id]?.interval = nil
            remindersPane.saveError = "“\(entry.title)” is in a calendar that does not accept changes."
            return
        }
        saveOnClose(movedDraft(details.draft, to: interval), over: entry, isRepeating: details.isRepeating)
    }

    /// Saves in the background; a failure goes to the alert of the main pane.
    internal func commit(_ draft: EntryDraft, over entry: TimelineEntry, span: EntryDetails.Span) {
        Task {
            do {
                try await save(draft, over: entry, span: span)
                savedMoves.insert(entry.id)
            } catch {
                // A move that was not saved goes back to where the entry is.
                edits[entry.id]?.interval = nil
                remindersPane.saveError = error.localizedDescription
            }
        }
    }

    /// Deletes `entry` from its calendar and reloads. Fixtures cannot be changed.
    internal func remove(_ entry: TimelineEntry, span: EntryDetails.Span) async throws {
        guard let store, showsRealData else {
            throw CocoaError(.featureUnsupported)
        }
        try await store.delete(entry, span: span)
        reload()
    }
}

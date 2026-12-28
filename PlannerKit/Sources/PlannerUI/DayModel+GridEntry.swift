import PlannerCore

extension DayModel {
    /// The draft of `entry` for the grid: what was read without a date takes the time of `slot`.
    internal func placed(_ entry: ParsedEntry, in slot: EventDraft) -> EntryDraft {
        switch entry.draft {
        case .event(var event):
            if entry.problems.contains(.noDate) {
                event.start = slot.start
                event.end = slot.end
            }
            return .event(event)

        case .reminder(var reminder):
            if reminder.dueDay == nil {
                reminder.dueDay = slot.start
                reminder.dueTime = slot.start
            }
            return .reminder(reminder)
        }
    }

    /// Saves what was typed into `slot` on the grid: the entries already `read` in its title or, when there
    /// are none, what the language model reads in it now, each placed as in `placed(_:in:)`. Without an API
    /// key the title is saved as it is.
    internal func addFromGrid(_ slot: EventDraft, read: [ParsedEntry]) async throws {
        guard readsText else {
            try await save(.event(await withCalendar(slot)), over: nil, span: .thisEvent)
            return
        }
        var entries = read
        if entries.isEmpty {
            entries = try await self.entries(fromText: slot.title, slot: slot.start)
        }
        for entry in entries {
            switch placed(entry, in: slot) {
            case .event(let event):
                try await save(.event(await withCalendar(event)), over: nil, span: .thisEvent)

            case .reminder(let reminder):
                try await save(.reminder(await withList(reminder)), over: nil, span: .thisEvent)
            }
        }
    }
}

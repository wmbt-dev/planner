import PlannerCore
import SwiftUI

extension EntryDraft {
    /// One line for a preview: the kind, the title, when, and for an event where and how often.
    internal var summary: String {
        switch self {
        case .event(let event):
            let when = event.isAllDay
                ? (event.start..<event.end).formatted(date: .abbreviated, time: .omitted)
                : (event.start..<event.end).formatted(date: .abbreviated, time: .shortened)
            let repeats = event.repeats == .never ? "" : event.repeats.title
            return ["Event", event.trimmedTitle, when, event.location, repeats]
                .filter { !$0.isEmpty }
                .joined(separator: " · ")

        case .reminder(let reminder):
            let day = reminder.dueDay?.formatted(date: .abbreviated, time: .omitted) ?? "No date"
            let time = reminder.dueTime?.formatted(date: .omitted, time: .shortened) ?? ""
            return ["Reminder", reminder.trimmedTitle, day, time]
                .filter { !$0.isEmpty }
                .joined(separator: " · ")
        }
    }
}

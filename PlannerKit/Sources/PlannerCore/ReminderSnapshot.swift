import Foundation

/// A Sendable copy of one reminder that has a due date.
public struct ReminderSnapshot: Sendable, Hashable, Identifiable {
    public let id: String
    public let title: String
    /// Gregorian, as EventKit gives it. No hour means the reminder is due on a day, not at a time.
    public let due: DateComponents
    public let calendarID: String
    /// Ticked in Reminders. Such a reminder is read only when the user asks to see completed ones.
    public let isCompleted: Bool

    public init(id: String, title: String, due: DateComponents, calendarID: String, isCompleted: Bool = false) {
        self.id = id
        self.title = title
        self.due = due
        self.calendarID = calendarID
        self.isCompleted = isCompleted
    }
}

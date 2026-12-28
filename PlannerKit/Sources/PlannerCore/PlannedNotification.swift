import Foundation

/// One local notification to schedule: an alert of an event, or the due time of a reminder.
public struct PlannedNotification: Sendable, Hashable, Identifiable {
    /// The same for the same alert of the same entry, so a refresh replaces it.
    public let id: String
    public let title: String
    /// When it is delivered.
    public let fire: Date
    /// When the event starts or the reminder is due.
    public let start: Date
    public let isAllDay: Bool
    /// What a tap opens: the day of the entry, see `DayLink`.
    public let link: URL?

    public init(entryID: String, title: String, fire: Date, start: Date, calendar: Calendar, isAllDay: Bool = false) {
        id = "\(entryID)|\(fire.timeIntervalSince1970)"
        self.title = title
        self.fire = fire
        self.start = start
        self.isAllDay = isAllDay
        link = DayLink.url(for: start, calendar: calendar)
    }
}

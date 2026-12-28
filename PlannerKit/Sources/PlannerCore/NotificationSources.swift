import Foundation

/// What the calendar says that notifications are planned from: a read of the days ahead.
public struct NotificationSources: Sendable, Hashable {
    public var events: [EventSnapshot]
    /// The alerts of the events that have any, by the id of the event.
    public var alerts: [String: [EntryAlert]]
    /// Open reminders; only one due at a time is notified.
    public var reminders: [ReminderSnapshot]

    public init(
        events: [EventSnapshot] = [],
        alerts: [String: [EntryAlert]] = [:],
        reminders: [ReminderSnapshot] = []
    ) {
        self.events = events
        self.alerts = alerts
        self.reminders = reminders
    }
}

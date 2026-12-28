import Foundation

/// What the user can leave out of a widget, each with a switch in the widget's own settings.
public enum WidgetPart: String, Sendable, CaseIterable {
    case allDayEvents = "All-Day Events"
    case allDayReminders = "All-Day Reminders"
    case events = "Events"
    case reminders = "Reminders"
    case weather = "Weather"
    case wombat = "Wombat"

    /// The part `entry` belongs to: an entry without a time counts as all-day.
    public static func of(_ entry: TimelineEntry) -> Self {
        switch (entry.kind, entry.interval == nil) {
        case (.reminder, true):
            .allDayReminders

        case (.reminder, false):
            .reminders

        case (_, true):
            .allDayEvents

        case (_, false):
            .events
        }
    }
}

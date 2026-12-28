import Foundation

/// The user's own pick of where new entries go, from the settings; without one the system's default is used.
public enum NewEntryDefault {
    /// Where the calendar picked for new events is kept in the defaults; absent for the system's default.
    public static let calendarKey = "newEventCalendarID"
    /// Where the list picked for new reminders is kept in the defaults; absent for the system's default.
    public static let listKey = "newReminderListID"

    /// The stored pick while it is still one of `choices`, the calendars or lists that accept new entries;
    /// `nil`, which stands for the system's default, when nothing is stored or the pick is gone or read-only.
    public static func id(stored: String?, in choices: [CalendarInfo]) -> String? {
        choices.contains { $0.id == stored } ? stored : nil
    }
}

import Foundation

/// A named group of calendars the user switches between.
public struct CalendarSet: Sendable, Hashable, Identifiable, Codable {
    /// Id of the built-in set that holds every calendar.
    public static let everythingID = "all"

    public let id: String
    public var name: String
    /// SF Symbol name. When `nil` the set button shows `code`.
    public var symbolName: String?
    /// Three-letter fallback shown when the set has no icon.
    public let code: String
    public var calendarIDs: Set<String>
    /// The calendar new events go to while this set is the one shown; `nil` for the pick in the settings.
    public var newEventCalendarID: String?
    /// The list new reminders go to while this set is the one shown; `nil` for the pick in the settings.
    public var newReminderListID: String?

    public init(id: String, name: String, symbolName: String?, code: String, calendarIDs: Set<String>) {
        self.id = id
        self.name = name
        self.symbolName = symbolName
        self.code = code
        self.calendarIDs = calendarIDs
    }
}

import Foundation

/// One mirror the user set up: events of the source calendars are copied into the target calendar.
public struct MirrorRule: Sendable, Hashable, Codable, Identifiable {
    /// A detail of the source event that a mirror may copy. The time is always copied; attendees never can be.
    public enum Field: String, Sendable, CaseIterable, Codable {
        case location = "copy_location"
        case notes = "copy_notes"
        case title = "copy_title"
    }

    public var id: String
    /// The name in the settings.
    public var name: String
    /// Where the events come from.
    public var sourceCalendarIDs: [String]
    /// Where the copies are written. Never one of the sources.
    public var targetCalendarID: String
    /// The details the copies carry.
    public var fields: Set<Field>
    /// The title of a copy when `fields` leaves the title out.
    public var placeholderTitle: String
    /// Whether all-day events are mirrored.
    public var includesAllDay: Bool
    /// Whether events that do not block time are mirrored: free, tentative and declined ones.
    public var includesFree: Bool
    /// How far back from today the mirror reaches, in days.
    public var daysBack: Int
    /// How far ahead of today the mirror reaches, in days.
    public var daysAhead: Int
    /// Whether the engine writes for this rule. A rule that is off is kept but does nothing.
    public var isEnabled: Bool

    /// Creates a rule; the defaults are those of a new one in the settings, which starts switched off.
    public init(
        id: String = UUID().uuidString,
        name: String = "",
        sourceCalendarIDs: [String] = [],
        targetCalendarID: String = "",
        fields: Set<Field> = [],
        placeholderTitle: String = "Busy",
        includesAllDay: Bool = false,
        includesFree: Bool = false,
        daysBack: Int = 7,
        daysAhead: Int = 60,
        isEnabled: Bool = false
    ) {
        self.id = id
        self.name = name
        self.sourceCalendarIDs = sourceCalendarIDs
        self.targetCalendarID = targetCalendarID
        self.fields = fields
        self.placeholderTitle = placeholderTitle
        self.includesAllDay = includesAllDay
        self.includesFree = includesFree
        self.daysBack = daysBack
        self.daysAhead = daysAhead
        self.isEnabled = isEnabled
    }
}

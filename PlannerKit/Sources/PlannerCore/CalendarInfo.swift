import Foundation

/// A calendar or reminder list as the timeline needs it: its name, colour and which of the two it is.
public struct CalendarInfo: Sendable, Hashable, Identifiable {
    public let id: String
    public let name: String
    /// Colour as 0xRRGGBB; PlannerCore cannot import a UI framework.
    public let colorHex: UInt32
    public let isReminderList: Bool
    /// The account it belongs to, often an email address. Tells calendars with the same name apart.
    public let accountName: String
    /// Whether events or reminders can be added to it; false for subscribed and read-only calendars.
    public let allowsModifications: Bool
    /// What "show as" can be for its events; empty when the calendar does not keep it.
    public let availabilities: [EventDraft.Availability]

    public init(
        id: String,
        name: String,
        colorHex: UInt32,
        isReminderList: Bool = false,
        accountName: String = "",
        allowsModifications: Bool = true,
        availabilities: [EventDraft.Availability] = []
    ) {
        self.id = id
        self.name = name
        self.colorHex = colorHex
        self.isReminderList = isReminderList
        self.accountName = accountName
        self.allowsModifications = allowsModifications
        self.availabilities = availabilities
    }
}

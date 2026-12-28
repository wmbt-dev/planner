import Foundation

/// An event the user is about to create, as the form edits it.
public struct EventDraft: Sendable, Hashable {
    /// How an event shows to people who look for free time.
    public enum Availability: Sendable, Hashable, CaseIterable {
        case busy
        case free
        case tentative
        case unavailable

        /// The name in the menu.
        public var title: String {
            switch self {
            case .busy:
                "Busy"

            case .free:
                "Free"

            case .tentative:
                "Tentative"

            case .unavailable:
                "Out of Office"
            }
        }
    }

    private static let lastHour = 23
    private static let defaultDuration = 3_600.0

    public var title = ""
    /// The calendar the event goes to, or `nil` while none is picked.
    public var calendarID: String?
    public var isAllDay = false
    /// Moving the start moves the end with it, so the event keeps its length.
    public var start: Date {
        didSet { end += start.timeIntervalSince(oldValue) }
    }
    /// Never before the start: an earlier value becomes the start.
    public var end: Date {
        didSet { end = max(end, start) }
    }
    public var location = ""
    /// The zone the times are meant in, or `nil` for a floating event, which is at the same hour everywhere.
    public var timeZoneID: String?
    public var repeats = EntryRepeat.never
    /// A moment on the last day the event repeats, or `nil` for no end. Unused while it does not repeat.
    public var repeatEnd: Date?
    public var alerts: [EntryAlert] = []
    /// `nil` leaves it to the calendar, which may not support it at all.
    public var availability: Availability?
    /// The URL as typed; `url` is what gets saved.
    public var link = ""
    public var notes = ""

    /// The link to save, or `nil` for none.
    public var url: URL? {
        typedLink(link)
    }

    /// The title without the white space around it, as it is saved.
    public var trimmedTitle: String {
        title.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// Whether the draft can be saved: it has a title and a calendar, and the URL is empty or a link.
    public var isValid: Bool {
        !trimmedTitle.isEmpty && calendarID != nil && isLinkOrEmpty(link)
    }

    /// A one-hour draft on `day`, starting at the whole hour after the time of `now`.
    /// From 23:00 on it starts at 23:00, so that it stays on `day`.
    public init(day: Date, now: Date, calendar: Calendar) {
        let hour = min(calendar.component(.hour, from: now) + 1, Self.lastHour)
        start = calendar.date(bySettingHour: hour, minute: 0, second: 0, of: day) ?? calendar.startOfDay(for: day)
        end = start + Self.defaultDuration
        timeZoneID = calendar.timeZone.identifier
    }

    /// A draft of an existing event, from `start` to `end`; the other fields are set one by one.
    public init(start: Date, end: Date) {
        self.start = start
        self.end = max(end, start)
    }

    /// A new event from `start`, one hour long unless `end` is given, with its times meant in the zone of `calendar`.
    public init(start: Date, end: Date?, calendar: Calendar) {
        self.init(start: start, end: end ?? start + Self.defaultDuration)
        timeZoneID = calendar.timeZone.identifier
    }

    /// Takes over what a reminder has in common with an event, when a new entry is switched from one to the other.
    public mutating func adopt(_ reminder: ReminderDraft) {
        title = reminder.title
        link = reminder.link
        notes = reminder.notes
    }
}

/// The calendar a new event goes to at first: `preferred` when it is one of `calendars`, otherwise the first of them.
public func newEventCalendarID(preferred: String?, in calendars: [CalendarInfo]) -> String? {
    calendars.contains { $0.id == preferred } ? preferred : calendars.first?.id
}

/// The calendars a new event can go to: no reminder lists, and only those that accept changes.
public func newEventCalendars(_ calendars: [CalendarInfo]) -> [CalendarInfo] {
    calendars.filter { !$0.isReminderList && $0.allowsModifications }
}

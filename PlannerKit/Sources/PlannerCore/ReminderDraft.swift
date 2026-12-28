import Foundation

/// A reminder the user is about to create. Nothing is saved until the calendar store takes it.
public struct ReminderDraft: Sendable, Hashable {
    /// How urgent a reminder is, with the numbers EventKit saves.
    public enum Priority: Int, Sendable, Hashable {
        case high = 1
        case low = 9
        case medium = 5
        case unset = 0

        /// What the editor offers, in menu order.
        public static let choices: [Self] = [.unset, .low, .medium, .high]

        /// The name in the menu.
        public var title: String {
            switch self {
            case .high:
                "High"

            case .low:
                "Low"

            case .medium:
                "Medium"

            case .unset:
                "None"
            }
        }

        /// The priority of a number from 0 to 9 as other apps may have saved it: 1 to 4 is high, 6 to 9 low.
        public init(level: Int) {
            self = Self(rawValue: level) ?? (level < Self.medium.rawValue ? .high : .low)
        }
    }

    /// As typed; `trimmedTitle` is what gets saved.
    public var title = ""
    /// The reminder list to save into, or `nil` while none is picked.
    public var listID: String?
    /// Any moment of the day the reminder is due, or `nil` for no due date.
    /// Without a day there is no time and nothing to repeat.
    public var dueDay: Date? {
        didSet {
            if dueDay == nil {
                dueTime = nil
                repeats = .never
            }
        }
    }
    /// A moment whose hour and minute say when on `dueDay` it is due, or `nil` for no time. Unused without `dueDay`.
    public var dueTime: Date?
    public var repeats = EntryRepeat.never
    /// A moment on the last day the reminder repeats, or `nil` for no end. Unused while it does not repeat.
    public var repeatEnd: Date?
    public var alerts: [EntryAlert] = []
    public var priority = Priority.unset
    /// The URL as typed; `url` is what gets saved.
    public var link = ""
    public var notes = ""

    /// The link to save, or `nil` for none.
    public var url: URL? {
        typedLink(link)
    }

    /// The title without the white space around it.
    public var trimmedTitle: String {
        title.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// Whether the draft can be saved: it has a title and a list, and the URL is empty or a link.
    public var isValid: Bool {
        !trimmedTitle.isEmpty && listID != nil && isLinkOrEmpty(link)
    }

    /// Creates an empty draft due on `dueDay`, the day on screen, at no time.
    public init(dueDay: Date?) {
        self.dueDay = dueDay
    }

    /// A draft of an existing reminder that is due as EventKit says; the reverse of `due(timeZone:)`.
    public init(due: DateComponents?, timeZone: TimeZone = .current) {
        var gregorian = Calendar(identifier: .gregorian)
        gregorian.timeZone = timeZone
        var components = due
        if due?.hour == nil {
            // Due on a day: that day wherever the user is.
            components?.timeZone = nil
        }
        dueDay = components.flatMap { gregorian.date(from: $0) }
        dueTime = due?.hour == nil ? nil : dueDay
    }

    /// The draft of a reminder typed straight into the page `scope` of the Reminders view, so that it shows there:
    /// due today in Today, tomorrow in Upcoming, else without a date; in a list's page, in that list.
    public init(title: String, in scope: ReminderScope, today: Date, calendar: Calendar) {
        switch scope {
        case .anytime, .linked, .list:
            self.init(dueDay: nil)

        case .today:
            self.init(dueDay: today)

        case .upcoming:
            self.init(dueDay: calendar.date(byAdding: .day, value: 1, to: today))
        }
        self.title = title
        if case let .list(listID) = scope {
            self.listID = listID
        }
    }

    /// The reminder lists of `calendars` that accept changes.
    public static func lists(in calendars: [CalendarInfo]) -> [CalendarInfo] {
        calendars.filter { $0.isReminderList && $0.allowsModifications }
    }

    /// Keeps the picked list while it still accepts changes, else picks the system's default list, else the first one.
    public mutating func pickList(from calendars: [CalendarInfo], systemDefaultID: String?) {
        let ids = Self.lists(in: calendars).map(\.id)
        listID = [listID, systemDefaultID].compactMap(\.self).first(where: ids.contains) ?? ids.first
    }

    /// Takes over what an event has in common with a reminder, when a new entry is switched from one to the other.
    public mutating func adopt(_ event: EventDraft) {
        title = event.title
        link = event.link
        notes = event.notes
    }

    /// The due date as EventKit wants it: Gregorian, with an hour and a minute only when a time is set.
    public func due(timeZone: TimeZone = .current) -> DateComponents? {
        guard let dueDay else {
            return nil
        }
        var gregorian = Calendar(identifier: .gregorian)
        gregorian.timeZone = timeZone
        var due = gregorian.dateComponents([.year, .month, .day], from: dueDay)
        if let dueTime {
            let time = gregorian.dateComponents([.hour, .minute], from: dueTime)
            due.hour = time.hour
            due.minute = time.minute
        }
        return due
    }
}

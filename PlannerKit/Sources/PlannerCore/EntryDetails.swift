import Foundation

/// An existing entry as the details pane shows it: what can be edited, as a draft, and what EventKit only lets read.
public struct EntryDetails: Sendable, Hashable {
    /// How much of a repeating event a save or a delete covers.
    public enum Span: Sendable, Hashable {
        case futureEvents
        case thisEvent
    }

    /// The answer of an invitee.
    public enum Status: Sendable, Hashable {
        case accepted
        case declined
        case delegated
        case pending
        case tentative
        case unknown

        /// The name next to the invitee.
        public var title: String {
            switch self {
            case .accepted:
                "Accepted"

            case .declined:
                "Declined"

            case .delegated:
                "Delegated"

            case .pending:
                "No Reply"

            case .tentative:
                "Maybe"

            case .unknown:
                "Unknown"
            }
        }
    }

    /// Someone invited to an event.
    public struct Participant: Sendable, Hashable, Identifiable {
        /// The position among the invitees: two of them can share a name.
        public let id: Int
        /// The name, or the email address when the calendar has no name.
        public let name: String
        public let status: Status
        public let isCurrentUser: Bool

        public init(id: Int, name: String, status: Status, isCurrentUser: Bool = false) {
            self.id = id
            self.name = name
            self.status = status
            self.isCurrentUser = isCurrentUser
        }
    }

    public var draft: EntryDraft
    /// False when the calendar does not accept changes: the entry is shown read-only.
    public var isEditable: Bool
    /// An event of a series: a save or a delete has to say whether it means this one or all future ones.
    public var isRepeating: Bool
    public var organizer: String?
    public var invitees: [Participant]

    /// The user's own answer, when the user is one of the invitees.
    public var myStatus: Status? {
        invitees.first(where: \.isCurrentUser)?.status
    }

    public init(
        draft: EntryDraft,
        isEditable: Bool,
        isRepeating: Bool = false,
        organizer: String? = nil,
        invitees: [Participant] = []
    ) {
        self.draft = draft
        self.isEditable = isEditable
        self.isRepeating = isRepeating
        self.organizer = organizer
        self.invitees = invitees
    }

    /// What is known of `entry` without the calendar store, read-only: for fixtures and for an entry that is gone.
    /// `day` is the day it is shown on, used when the entry has no time.
    public init(showing entry: TimelineEntry, on day: Date) {
        switch entry.kind {
        case .event:
            var event = EventDraft(start: entry.interval?.start ?? day, end: entry.interval?.end ?? day)
            event.title = entry.title
            event.calendarID = entry.calendarIDs.first
            event.isAllDay = entry.isAllDay
            event.location = entry.location ?? ""
            self.init(draft: .event(event), isEditable: false)

        case .reminder:
            var reminder = ReminderDraft(dueDay: entry.interval?.start ?? day)
            reminder.title = entry.title
            reminder.listID = entry.calendarIDs.first
            reminder.dueTime = entry.interval?.start
            self.init(draft: .reminder(reminder), isEditable: false)
        }
    }

    /// The identifier EventKit has for the item behind `entry`, and the start or due moment that tells the
    /// occurrences of a series apart. `nil` for an entry that did not come from the calendar store.
    public static func source(of entry: TimelineEntry) -> (identifier: String, moment: Date)? {
        let id = entry.id
        guard let split = id.lastIndex(of: "@"), let seconds = Double(id[id.index(after: split)...]) else {
            return nil
        }
        return (String(id[..<split]), Date(timeIntervalSince1970: seconds))
    }
}

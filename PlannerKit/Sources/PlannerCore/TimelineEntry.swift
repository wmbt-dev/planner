import Foundation

/// One block on the day timeline: a calendar event or a reminder.
public struct TimelineEntry: Sendable, Hashable, Identifiable {
    /// What the entry is. Events draw as filled blocks, reminders as outlined blocks with a checkbox.
    public enum Kind: Sendable, Hashable {
        case event
        case reminder
    }

    public let id: String
    public var title: String
    public var kind: Kind
    /// Where the entry sits on the rail. `nil` means untimed: it lives in the strip above the rail.
    public var interval: DateInterval?
    /// Source calendars or reminder lists. More than one means a merged duplicate.
    public var calendarIDs: [String]
    /// Of a merged duplicate, the id of the copy in each calendar after the first; the first is the entry itself.
    public var copyIDs: [String: String] = [:]
    public var location: String?
    /// Name of the call service, such as "Zoom", when a join link was detected.
    public var joinService: String?
    /// The link the Join button opens. Fixtures have a `joinService` without one.
    public var callURL: URL?
    public var isAllDay: Bool
    public var isHidden: Bool
    public var isCompleted: Bool
    /// A reminder whose due date has passed; it rolls over to today.
    public var isOverdue: Bool
    /// Keys of the calendar events behind the entry; empty for a reminder.
    public var hideKeys: [HideKey]
    /// An invitation the user has not answered.
    public var needsAnswer: Bool
    /// The calendar whose copy holds that invitation: of a merged duplicate, not always the first.
    public var answerCalendarID: String?
    /// What the app keeps its own settings for the event by, see `EventSnapshot.stableID`.
    public var stableID: String?
    /// An occurrence of a series of events, which can be muted as a whole.
    public var isRepeating = false
    /// Planner's own notifications for it are off, see `Mutes`.
    public var isMuted = false
    /// The reminders the notes of the event mention, by `ReminderItem.externalID`, see `ReminderMention`.
    public var linkedReminders: [String] = []

    public init(
        id: String,
        title: String,
        kind: Kind = .event,
        interval: DateInterval? = nil,
        calendarIDs: [String] = [],
        location: String? = nil,
        joinService: String? = nil,
        callURL: URL? = nil,
        isAllDay: Bool = false,
        isHidden: Bool = false,
        isCompleted: Bool = false,
        isOverdue: Bool = false,
        hideKeys: [HideKey] = [],
        needsAnswer: Bool = false
    ) {
        self.id = id
        self.title = title
        self.kind = kind
        self.interval = interval
        self.calendarIDs = calendarIDs
        self.location = location
        self.joinService = joinService
        self.callURL = callURL
        self.isAllDay = isAllDay
        self.isHidden = isHidden
        self.isCompleted = isCompleted
        self.isOverdue = isOverdue
        self.hideKeys = hideKeys
        self.needsAnswer = needsAnswer
    }

    /// The copy of a merged duplicate that is in `calendarID`, as an entry of its own.
    /// The entry itself for its first calendar and for a calendar it is not in.
    public func copy(in calendarID: String) -> Self {
        guard let copyID = copyIDs[calendarID] else {
            return self
        }
        var copy = Self(
            id: copyID,
            title: title,
            kind: kind,
            interval: interval,
            calendarIDs: [calendarID],
            location: location,
            joinService: joinService,
            callURL: callURL,
            isAllDay: isAllDay,
            isHidden: isHidden,
            isCompleted: isCompleted,
            isOverdue: isOverdue,
            hideKeys: hideKeys,
            needsAnswer: needsAnswer
        )
        // One event to the user, whichever calendar's copy is looked at.
        copy.stableID = stableID
        copy.isRepeating = isRepeating
        copy.isMuted = isMuted
        copy.linkedReminders = linkedReminders
        return copy
    }
}

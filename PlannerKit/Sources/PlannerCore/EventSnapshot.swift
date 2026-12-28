import Foundation

/// A Sendable copy of one calendar event occurrence.
public struct EventSnapshot: Sendable, Hashable, Identifiable {
    public let id: String
    /// Identifier from the calendar server, shared by the occurrences of a series; may be missing before a sync.
    public let externalID: String?
    /// When the occurrence was first planned to start; for a moved one of a series, not its `start`.
    public let occurrence: Date
    public let title: String
    public let start: Date
    public let end: Date
    public let isAllDay: Bool
    public let calendarID: String
    public let location: String?
    public let callLink: CallLink?
    /// The notes, as far as mirroring needs them: a mirror may copy them, and a copy carries its marker there.
    public let notes: String?
    /// False for an event shown as free or tentative, a declined or tentatively accepted invitation and a cancelled
    /// event.
    public let blocksTime: Bool
    /// An invitation the user has not answered: the user is among the invitees, with no reply yet.
    public let needsAnswer: Bool
    /// Whether the event is one of a series: it repeats, or is an occurrence that was changed by itself.
    public let isOfSeries: Bool

    /// A name for the event that is the same on every device of the account and after it is moved or edited:
    /// the server's identifier, with the planned start for one of a series. `nil` before the account gave one.
    public var stableID: String? {
        externalID.map { isOfSeries ? "\($0)@\(occurrence.timeIntervalSince1970)" : $0 }
    }
    /// An occurrence of a series.
    public let isRepeating: Bool

    /// The marker of the mirror rule that made this event, or `nil` for an ordinary event.
    public var mirror: MirrorMarker? {
        MirrorMarker(notes: notes)
    }

    public init(
        id: String,
        title: String,
        start: Date,
        end: Date,
        isAllDay: Bool = false,
        calendarID: String = "",
        location: String? = nil,
        callLink: CallLink? = nil,
        externalID: String? = nil,
        occurrence: Date? = nil,
        notes: String? = nil,
        blocksTime: Bool = true,
        needsAnswer: Bool = false,
        isOfSeries: Bool = false,
        isRepeating: Bool = false
    ) {
        self.id = id
        self.externalID = externalID
        self.occurrence = occurrence ?? start
        self.title = title
        self.start = start
        self.end = end
        self.isAllDay = isAllDay
        self.calendarID = calendarID
        self.location = location
        self.callLink = callLink
        self.notes = notes
        self.blocksTime = blocksTime
        self.needsAnswer = needsAnswer
        self.isOfSeries = isOfSeries
        self.isRepeating = isRepeating
    }
}

/// Orders snapshots by start date; equal starts fall back to end, then title, so the order is deterministic.
public func sortedByStart(_ snapshots: [EventSnapshot]) -> [EventSnapshot] {
    snapshots.sorted { ($0.start, $0.end, $0.title) < ($1.start, $1.end, $1.title) }
}

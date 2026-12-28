import Foundation

/// An alert of an event or a reminder.
public enum EntryAlert: Sendable, Hashable {
    /// So many seconds before the entry starts; negative for after it.
    case before(TimeInterval)
    /// At a moment of its own, wherever the entry moves.
    case onDate(Date)

    /// The times before the start that the editor offers, in seconds.
    public enum Offset: TimeInterval, Sendable, CaseIterable {
        case atStart = 0
        case fifteenMinutes = 900
        case fiveMinutes = 300
        case oneDay = 86_400
        case oneHour = 3_600
        case tenMinutes = 600
        case thirtyMinutes = 1_800
        case twoDays = 172_800
        case twoHours = 7_200
    }

    /// The seconds before the start that the editor offers, shortest first.
    public static let offsets: [TimeInterval] = Offset.allCases.map(\.rawValue).sorted()

    /// The alert of an alarm as EventKit stores it: a date wins, and an offset before the start is negative there.
    public init(absoluteDate: Date?, relativeOffset: TimeInterval) {
        self = absoluteDate.map(Self.onDate) ?? .before(0 - relativeOffset)
    }
}

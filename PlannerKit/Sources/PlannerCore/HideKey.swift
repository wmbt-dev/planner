import Foundation

/// What a hidden event is recognised by after a reload: its external identifier and occurrence, or failing that a
/// fingerprint of title and time, because an account may hand out a new identifier.
///
/// A moved event that also got a new identifier shows again, which is the safe failure.
public struct HideKey: Sendable, Hashable, Codable {
    private let externalID: String?
    private let occurrence: Date
    private let fingerprint: DuplicateKey

    /// What the occurrences of a series share; `nil` before a sync.
    internal var seriesID: String? {
        externalID
    }

    public init(_ event: EventSnapshot, calendar: Calendar) {
        externalID = event.externalID
        occurrence = event.isAllDay ? floatingDay(of: event.occurrence, calendar: calendar) : event.occurrence
        fingerprint = DuplicateKey(event, calendar: calendar)
    }

    /// Whether both keys stand for the same event.
    public func matches(_ other: Self) -> Bool {
        (externalID != nil && externalID == other.externalID && occurrence == other.occurrence)
            || fingerprint == other.fingerprint
    }
}

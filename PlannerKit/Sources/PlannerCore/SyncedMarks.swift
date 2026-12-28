import Foundation

/// The hidden events and the muted events and series: the part of the saved state that means the same on every
/// device, so it syncs. Events are known by what their account calls them; a reminder, a calendar and a list
/// have another identifier on each device, so their mutes stay on the device.
public struct SyncedMarks: Sendable, Hashable, Codable {
    /// The key of the marks in the defaults, and in iCloud.
    public static let defaultsKey = "syncedMarks"

    internal var hidden: [HideKey] = []
    internal var mutedEvents: [HideKey] = []
    internal var mutedSeries: Set<String> = []

    internal init(hidden: [HideKey], mutedEvents: [HideKey], mutedSeries: Set<String>) {
        self.hidden = hidden
        self.mutedEvents = mutedEvents
        self.mutedSeries = mutedSeries
    }

    /// Reads marks as `encoded()` wrote them; `nil` when there are none or they do not read.
    public init?(data: Data?) {
        guard let data, let marks = try? JSONDecoder().decode(Self.self, from: data) else {
            return nil
        }
        self = marks
    }

    /// The marks as data for the defaults.
    public func encoded() -> Data? {
        try? JSONEncoder().encode(self)
    }
}

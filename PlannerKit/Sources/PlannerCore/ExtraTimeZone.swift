import Foundation

/// A time zone the timeline shows beside the local hours, with the user's own short name for it.
public struct ExtraTimeZone: Sendable, Hashable, Codable, Identifiable {
    /// The clock of a zone at one hour line of the grid.
    public struct HourMark: Sendable, Hashable {
        /// The moment of the hour line.
        public let instant: Date
        /// The hour of the zone's day at that moment, from 0 to 23.
        public let hour: Int
        /// The minutes past that hour: not 0 in a zone a half or a quarter of an hour off the local one.
        public let minute: Int
    }

    /// The user defaults key the list is saved under.
    public static let defaultsKey = "extraTimeZones"
    private static let secondsPerHour = 3_600.0

    /// The identifier of the zone, such as "Asia/Kolkata". A zone is in the list once.
    public let id: String
    /// The user's short name for the zone; empty to show its city.
    public var label: String

    /// The zone itself; GMT for an identifier the system does not know.
    public var zone: TimeZone {
        TimeZone(identifier: id) ?? .gmt
    }

    /// What stands above the zone's column: the label, or without one the city of the identifier.
    public var title: String {
        let own = label.trimmingCharacters(in: .whitespaces)
        return own.isEmpty ? city : own
    }

    /// The last part of the identifier, such as "Buenos Aires".
    public var city: String {
        (id.split(separator: "/").last.map(String.init) ?? id).replacing("_", with: " ")
    }

    /// The zone `id` under `label`.
    public init(id: String, label: String = "") {
        self.id = id
        self.label = label
    }

    /// The list saved as `data`, without zones this system does not know; empty when it cannot be read.
    public static func list(data: Data) -> [Self] {
        do {
            return try JSONDecoder().decode([Self].self, from: data).filter { TimeZone(identifier: $0.id) != nil }
        } catch {
            return []
        }
    }

    /// What to save under `defaultsKey` for `list`.
    public static func data(_ list: [Self]) -> Data {
        do {
            return try JSONEncoder().encode(list)
        } catch {
            assertionFailure("Time zones do not encode: \(error)")
            return Data()
        }
    }

    /// The zone's clock at `instant`, whatever daylight-saving rule holds there at that moment.
    public func mark(at instant: Date) -> HourMark {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = zone
        let clock = calendar.dateComponents([.hour, .minute], from: instant)
        return HourMark(instant: instant, hour: clock.hour ?? 0, minute: clock.minute ?? 0)
    }

    /// The zone's clock at each of the `count` hour lines of the grid, the first at `dayStart`. The lines are
    /// an hour apart as the grid draws them, so a clock change in this zone shows as a skipped or repeated hour.
    public func hourMarks(from dayStart: Date, count: Int) -> [HourMark] {
        (0..<max(count, 0)).map { mark(at: dayStart.addingTimeInterval(Double($0) * Self.secondsPerHour)) }
    }
}

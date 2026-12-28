import Foundation

/// What the map said of places and ways, kept on this device from one launch to the next, so that the travel
/// times are there at once. Not synced: a way from where one device is says nothing of another.
public struct TravelCache: Codable, Sendable {
    /// A way that was asked about.
    public struct Way: Hashable, Codable, Sendable {
        /// Where it starts.
        public let from: Coordinate
        /// Where it ends.
        public let destination: Coordinate
        /// How the user travels.
        public let mode: TravelMode
        /// When to be there.
        public let arrival: Date

        /// A way from `from` to `destination` by `mode`, to be there at `arrival`.
        public init(from: Coordinate, destination: Coordinate, mode: TravelMode, arrival: Date) {
            self.from = from
            self.destination = destination
            self.mode = mode
            self.arrival = arrival
        }
    }

    /// What the map said of a way, and when.
    public struct Answer: Codable, Sendable {
        /// When the map was asked.
        public let fetched: Date
        /// What it said.
        public let estimate: TravelEstimate

        /// The answer `estimate`, given at `fetched`.
        public init(fetched: Date, estimate: TravelEstimate) {
            self.fetched = fetched
            self.estimate = estimate
        }
    }

    /// The user defaults key the cache is kept under.
    public static let defaultsKey = "travelCache"

    // shortcut: the places are kept for good, a line of text each; drop the ones not asked about for a month
    // when the cache grows past what user defaults should hold.
    /// The places found, by what was searched for.
    public var places: [String: MapPlace]
    /// The answers, by the way asked about.
    public var ways: [Way: Answer]

    /// A cache of `places` and `ways`.
    public init(places: [String: MapPlace] = [:], ways: [Way: Answer] = [:]) {
        self.places = places
        self.ways = ways
    }

    /// The cache stored as `data`, without the ways to be somewhere before `day`: those days are over. Empty
    /// when `data` is none.
    public init(data: Data, since day: Date) {
        let stored = try? JSONDecoder().decode(Self.self, from: data)
        self.init(places: stored?.places ?? [:], ways: (stored?.ways ?? [:]).filter { $0.key.arrival >= day })
    }

    /// The cache as it is stored.
    public func encoded() -> Data {
        (try? JSONEncoder().encode(self)) ?? Data()
    }
}

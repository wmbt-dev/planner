import Foundation

/// What the user set for the way to one event: where it starts and how early to be there. Kept by the app, not
/// in the calendar.
public struct TravelPlan: Sendable, Hashable, Codable {
    /// Where a way starts.
    public enum Start: Sendable, Hashable, Codable {
        /// Where the device is.
        case current
        /// An address typed for this event.
        case custom(String)
        /// The place of the event before this one on its day.
        case previous
        /// A place saved in the settings, by its name.
        case saved(String)

        /// The name in a menu.
        public var title: String {
            switch self {
            case .current:
                "Current Location"

            case let .custom(address):
                address

            case .previous:
                "Previous Event"

            case let .saved(name):
                name
            }
        }
    }

    // shortcut: plans are never removed, and one is lost when an account hands its event a new identifier; prune
    // those of past events when the saved plans near the megabyte iCloud keeps for the app.
    /// The user defaults key of the plans, by the id of the entry.
    public static let defaultsKey = "travelPlans"
    /// The user defaults key of the minutes to arrive early when an event has no plan of its own.
    public static let earlyKey = "travelArriveEarly"
    /// The minutes early the user picks from.
    public static let earlyOptions = Array(stride(from: 0, through: longestEarly, by: earlyStep))
    private static let earlyStep = 5
    private static let longestEarly = 30

    /// Where the way starts; `nil` for the starting point of the settings.
    public var start: Start?
    /// The minutes to be there before the start; `nil` for those of the settings.
    public var early: Int?
    /// How the user gets there; `nil` for the transport of the settings.
    public var mode: TravelMode?
    /// Whether the user wants no travel time for this event.
    public var isOff = false

    /// The plan of an event the user set nothing for.
    public init(start: Start? = nil, early: Int? = nil, mode: TravelMode? = nil) {
        self.start = start
        self.early = early
        self.mode = mode
    }

    /// Reads a saved plan. One saved before a property existed gets that property's value of an event the user
    /// set nothing for.
    public init(from decoder: any Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        start = try values.decodeIfPresent(Start.self, forKey: .start)
        early = try values.decodeIfPresent(Int.self, forKey: .early)
        mode = try values.decodeIfPresent(TravelMode.self, forKey: .mode)
        isOff = try values.decodeIfPresent(Bool.self, forKey: .isOff) ?? false
    }

    /// The plans saved as `data`; none when it does not read.
    public static func all(in data: Data) -> [String: Self] {
        (try? JSONDecoder().decode([String: Self].self, from: data)) ?? [:]
    }

    /// `plans` with `plan` for the entry `id`, as data to save; a plan that sets nothing is not kept.
    public static func data(_ plans: [String: Self], setting plan: Self, for id: String) -> Data {
        var plans = plans
        plans[id] = plan == Self() ? nil : plan
        return (try? JSONEncoder().encode(plans)) ?? Data()
    }

    /// What the plan of `entry` is kept by: the same on every device and after the event is moved, where the
    /// account names the event.
    public static func id(of entry: TimelineEntry) -> String {
        entry.stableID ?? entry.id
    }

    /// Where the way starts when an event says nothing: what the settings hold as `stored` if it still names one
    /// of `places`, else the first of them, else where the device is.
    public static func defaultStart(stored: String?, places: [SavedPlace]) -> Start {
        let usable = places.filter(\.isUsable)
        if stored == SavedPlace.currentLocation {
            return .current
        }
        return (usable.first { $0.name == stored } ?? usable.first).map { .saved($0.name) } ?? .current
    }

    /// The location of the event before the one called `id` that starts at `start`: among `entries`, the
    /// timed event with a place that ends last before then.
    public static func previousLocation(before start: Date, among entries: [TimelineEntry], not id: String) -> String? {
        entries
            .filter { entry in
                entry.kind == .event && !entry.isAllDay && entry.id != id
                    && MapPlace.query(for: entry.location) != nil
                    && (entry.interval?.end ?? .distantFuture) <= start
            }
            .max { ($0.interval?.end ?? .distantPast) < ($1.interval?.end ?? .distantPast) }?
            .location
    }

    /// The name of `minutes` early, such as "15 min early".
    public static func earlyTitle(_ minutes: Int) -> String {
        minutes == 0 ? "On time" : "\(minutes) min early"
    }
}

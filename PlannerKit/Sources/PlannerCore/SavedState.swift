import Foundation

/// What the app itself remembers between launches; everything else comes from the system calendars.
public struct SavedState: Sendable, Hashable, Codable {
    /// The sets the user made, in the order they were made. A set may name calendars that are gone.
    public private(set) var sets: [CalendarSet] = []
    /// The set the user picked.
    public var activeSetID = CalendarSet.everythingID
    // shortcut: rows of past events are never removed, prune by date once the list gets slow to save.
    private var hidden: [HideKey] = []
    /// The mirror rules the user made, in the order they were made. Only the Mac shows and runs them.
    public private(set) var mirrorRules: [MirrorRule] = []
    /// What the user muted Planner's notifications for.
    public var mutes = Mutes()

    /// The hidden and muted events, which sync between the user's devices.
    public var synced: SyncedMarks {
        get { SyncedMarks(hidden: hidden, mutedEvents: mutes.events, mutedSeries: mutes.series) }
        set {
            hidden = newValue.hidden
            mutes.events = newValue.mutedEvents
            mutes.series = newValue.mutedSeries
        }
    }

    /// The state of a first launch.
    public init() {
        // Every property has its default.
    }

    /// Reads a saved state. One saved before a property existed gets that property's first-launch value.
    public init(from decoder: any Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        sets = try values.decodeIfPresent([CalendarSet].self, forKey: .sets) ?? []
        activeSetID = try values.decodeIfPresent(String.self, forKey: .activeSetID) ?? CalendarSet.everythingID
        hidden = try values.decodeIfPresent([HideKey].self, forKey: .hidden) ?? []
        mirrorRules = try values.decodeIfPresent([MirrorRule].self, forKey: .mirrorRules) ?? []
        mutes = try values.decodeIfPresent(Mutes.self, forKey: .mutes) ?? Mutes()
    }

    /// The state saved in the user defaults under `key`, or a fresh one when there is none, with the hidden
    /// and muted events as they last synced.
    public static func read(key: String) -> Self {
        // shortcut: the last device to change them wins as a whole, merge per event once two devices are used at once.
        var state = stored(key: key)
        if let marks = SyncedMarks(data: UserDefaults.standard.data(forKey: SyncedMarks.defaultsKey)) {
            state.synced = marks
        }
        return state
    }

    private static func stored(key: String) -> Self {
        guard let data = UserDefaults.standard.data(forKey: key) else {
            return Self()
        }
        do {
            return try JSONDecoder().decode(Self.self, from: data)
        } catch {
            // The next save overwrites it, so keep a copy.
            UserDefaults.standard.set(data, forKey: key + ".unreadable")
            return Self()
        }
    }

    /// The built-in "Everything" set, which holds all of `calendars`, then the user's own.
    public func allSets(calendars: [CalendarInfo]) -> [CalendarSet] {
        let everything = CalendarSet(
            id: CalendarSet.everythingID,
            name: "Everything",
            symbolName: "calendar",
            code: "ALL",
            calendarIDs: Set(calendars.map(\.id))
        )
        return [everything] + sets
    }

    /// Adds `set`, or replaces the one with its id.
    public mutating func save(_ set: CalendarSet) {
        if let index = sets.firstIndex(where: { $0.id == set.id }) {
            sets[index] = set
        } else {
            sets.append(set)
        }
    }

    /// Deletes a set. "Everything" takes over when it was the picked one.
    public mutating func deleteSet(_ setID: String) {
        sets.removeAll { $0.id == setID }
        if activeSetID == setID {
            activeSetID = CalendarSet.everythingID
        }
    }

    /// Adds `rule`, or replaces the one with its id.
    public mutating func save(_ rule: MirrorRule) {
        if let index = mirrorRules.firstIndex(where: { $0.id == rule.id }) {
            mirrorRules[index] = rule
        } else {
            mirrorRules.append(rule)
        }
    }

    /// Deletes a mirror rule. The copies it made stay in the target calendar.
    public mutating func deleteMirrorRule(_ ruleID: String) {
        mirrorRules.removeAll { $0.id == ruleID }
    }

    /// Hides or unhides `entry` with every event merged into it.
    public mutating func setHidden(_ isHidden: Bool, for entry: TimelineEntry) {
        hidden.removeAll { saved in entry.hideKeys.contains { saved.matches($0) } }
        if isHidden {
            hidden += entry.hideKeys
        }
    }

    /// `entries` with the hidden ones marked. A merged entry is hidden only when all its events are.
    public func markingHidden(_ entries: [TimelineEntry]) -> [TimelineEntry] {
        entries.map { original in
            var entry = original
            entry.isHidden = !entry.hideKeys.isEmpty && entry.hideKeys.allSatisfy(hides)
            return entry
        }
    }

    /// `entries` with the hidden and the muted ones marked.
    public func marking(_ entries: [TimelineEntry]) -> [TimelineEntry] {
        mutes.marking(markingHidden(entries))
    }

    /// Whether the event behind `key` is hidden.
    internal func hides(_ key: HideKey) -> Bool {
        hidden.contains { $0.matches(key) }
    }
}

import MapStore
import PlannerCore
import SwiftUI

/// The way to one event: how long, when to be there, and the route in Apple Maps. Looks up the place and the
/// time with the travel settings and the event's own plan. `TravelLabel` shows it.
internal struct Travel: Equatable {
    private static let store = AppleMaps()
    /// The lookup for an entry that the next one waits for.
    @MainActor private static var pending: Task<Void, Never>?
    /// Set for a lookup that must not ask the map: only what it said before, on this launch or an earlier one.
    @TaskLocal private static var savedOnly = false

    internal let estimate: TravelEstimate
    /// When to be there: the start, less the minutes early.
    internal let arrival: Date
    /// The link that opens the route in Apple Maps.
    internal let route: URL?

    /// The place `location` names, the location of an event or an address as typed; `nil` when it names none.
    internal static func place(for location: String?) async -> MapPlace? {
        guard let query = MapPlace.query(for: location) else {
            return nil
        }
        return await store.place(for: query, savedOnly: savedOnly)
    }

    /// The address at `point`, see `AppleMaps.address(at:)`.
    internal static func address(at point: Coordinate) async -> String? {
        await store.address(at: point)
    }

    /// The way to `entry`, see `lookup(to:entryID:start:isAllDay:previous:)`; `nil` as well when it is no event
    /// with a time and a place the map knows.
    @MainActor
    internal static func lookup(for entry: TimelineEntry, previous: String?) async -> Self? {
        // One event after another, each shown as its answer comes: all at once is what Apple Maps throttles.
        let earlier = pending
        let mine = Task {
            await earlier?.value
            return await find(for: entry, previous: previous)
        }
        pending = Task { _ = await mine.value }
        return await mine.value
    }

    /// The way to `entry` as the map gave it before, on this launch or an earlier one, without asking it: there
    /// at once, to show until `lookup(for:previous:)` has today's answer.
    internal static func saved(for entry: TimelineEntry, previous: String?) async -> Self? {
        await $savedOnly.withValue(true) {
            await find(for: entry, previous: previous)
        }
    }

    /// As `lookup(to:entryID:start:isAllDay:previous:)`, without asking the map: see `saved(for:previous:)`.
    internal static func saved(
        to place: MapPlace,
        entryID: String,
        start: Date,
        isAllDay: Bool,
        previous: String?
    ) async -> Self? {
        await $savedOnly.withValue(true) {
            await lookup(to: place, entryID: entryID, start: start, isAllDay: isAllDay, previous: previous)
        }
    }

    private static func find(for entry: TimelineEntry, previous: String?) async -> Self? {
        guard UserDefaults.standard.bool(forKey: TravelEstimate.isOnKey), entry.kind == .event,
            let start = entry.interval?.start, let place = await place(for: entry.location)
        else {
            return nil
        }
        return await lookup(
            to: place,
            entryID: TravelPlan.id(of: entry),
            start: start,
            isAllDay: entry.isAllDay,
            previous: previous
        )
    }

    /// The way to `place` for the entry `entryID` that starts at `start`; `nil` when the setting is off, the
    /// event is not one to travel to, or the map has no answer. Only this asks for the location
    internal static func lookup(
        to place: MapPlace,
        entryID: String,
        start: Date,
        isAllDay: Bool,
        previous: String?
    ) async -> Self? {
        let defaults = UserDefaults.standard
        guard defaults.bool(forKey: TravelEstimate.isOnKey),
            TravelEstimate.isShown(start: start, isAllDay: isAllDay, now: .now)
        else {
            return nil
        }
        let plan = TravelPlan.all(in: defaults.data(forKey: TravelPlan.defaultsKey) ?? Data())[entryID] ?? TravelPlan()
        if plan.isOff {
            return nil
        }
        let places = SavedPlace.all(in: defaults.data(forKey: SavedPlace.defaultsKey) ?? Data())
        let usual = TravelPlan.defaultStart(stored: defaults.string(forKey: SavedPlace.startKey), places: places)
        // No event before this one: the way starts where it usually does.
        let origin = plan.start == .previous && previous == nil ? usual : plan.start ?? usual
        let mode = plan.mode ?? defaults.string(forKey: TravelMode.defaultsKey).flatMap(TravelMode.init) ?? .car
        let due = TravelEstimate.arrival(
            start: start,
            minutesEarly: plan.early ?? defaults.integer(forKey: TravelPlan.earlyKey)
        )
        let from: Coordinate?
        switch origin {
        case .current:
            from = await WeatherModel.shared.coordinate()

        case let .custom(address):
            from = await Self.place(for: address)?.coordinate

        case .previous:
            from = await Self.place(for: previous)?.coordinate

        case let .saved(name):
            let address = places.first { $0.name == name }?.address
            from = await Self.place(for: address)?.coordinate
        }
        guard let from,
            let answer = await store.travelTime(
                from: from,
                to: place.coordinate,
                by: mode,
                arriving: due,
                savedOnly: savedOnly
            )
        else {
            return nil
        }
        return Self(
            estimate: answer,
            arrival: due,
            // Without a start Maps goes from where the device is, and follows it.
            route: place.routeLink(from: origin == .current ? nil : from, by: mode)
        )
    }
}

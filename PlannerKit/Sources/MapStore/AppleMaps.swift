import Foundation
import MapKit
import PlannerCore

/// Apple Maps: the place behind a location as typed, and how long the way between two points takes. The only
/// code that searches the map or asks for directions; only Sendable values leave it. Every failure is quiet:
/// without a network or an answer there is no place and no travel time. Reads only, and nothing of the calendar.
public actor AppleMaps {
    /// The places found by what was searched for; `nil` for what the map does not know.
    private var places: [String: MapPlace?]
    /// What the map said of each way, and when that was asked.
    private var ways: [TravelCache.Way: TravelCache.Answer]

    /// Creates the service with what it learned on earlier launches, less the ways of days gone by; nothing
    /// is asked until a place or a travel time is.
    public init() {
        let cache = TravelCache(
            data: UserDefaults.standard.data(forKey: TravelCache.defaultsKey) ?? Data(),
            since: Calendar.current.startOfDay(for: .now)
        )
        places = cache.places
        ways = cache.ways
    }

    private static func item(at point: Coordinate) -> MKMapItem {
        MKMapItem(location: CLLocation(latitude: point.latitude, longitude: point.longitude), address: nil)
    }

    private static func transport(_ mode: TravelMode) -> MKDirectionsTransportType {
        switch mode {
        case .car:
            .automobile

        case .cycle:
            .cycling

        case .transit:
            .transit

        case .walk:
            .walking
        }
    }

    /// Keeps what is known on this device for the next launch.
    private func save() {
        let cache = TravelCache(places: places.compactMapValues(\.self), ways: ways)
        UserDefaults.standard.set(cache.encoded(), forKey: TravelCache.defaultsKey)
    }

    /// The first place the map finds for `query`, see `MapPlace.query(for:)`; asked once per query. With
    /// `savedOnly` the map is not asked: only what it said before.
    public func place(for query: String, savedOnly: Bool = false) async -> MapPlace? {
        if let known = places[query] {
            return known
        }
        if savedOnly {
            return nil
        }
        let request = MKLocalSearch.Request()
        request.naturalLanguageQuery = query
        do {
            let found = try await MKLocalSearch(request: request).start().mapItems.first
            let place = found.map { item in
                MapPlace(
                    name: item.name ?? query,
                    coordinate: Coordinate(
                        latitude: item.location.coordinate.latitude,
                        longitude: item.location.coordinate.longitude
                    )
                )
            }
            places[query] = .some(place)
            save()
            return place
        } catch let error as MKError where error.code == .placemarkNotFound {
            // The map's answer, not a failure: remembered, so that "Room 4" is not searched for again.
            places[query] = .some(nil)
            return nil
        } catch {
            return nil
        }
    }

    /// The address at `point` on one line, for the home address of the settings; `nil` when the map has none.
    public func address(at point: Coordinate) async -> String? {
        let location = CLLocation(latitude: point.latitude, longitude: point.longitude)
        let found = try? await MKReverseGeocodingRequest(location: location)?.mapItems.first
        return MapPlace.query(for: found?.address?.fullAddress)
    }

    /// How long it takes from `origin` to `destination` by `mode` to be there at `arrival`, and when to leave;
    /// `nil` when Apple Maps has no way. Asked once per way, and again after `TravelEstimate.refreshInterval`.
    /// With `savedOnly` the map is not asked: only what it said before, however long ago.
    public func travelTime(
        from origin: Coordinate,
        to destination: Coordinate,
        by mode: TravelMode,
        arriving arrival: Date,
        savedOnly: Bool = false
    ) async -> TravelEstimate? {
        let way = TravelCache.Way(from: origin.rounded, destination: destination, mode: mode, arrival: arrival)
        if let known = ways[way],
            savedOnly || Date.now.timeIntervalSince(known.fetched) < TravelEstimate.refreshInterval {
            return known.estimate
        }
        if savedOnly {
            return nil
        }
        let request = MKDirections.Request()
        request.source = Self.item(at: origin)
        request.destination = Self.item(at: destination)
        request.transportType = Self.transport(mode)
        request.arrivalDate = arrival
        do {
            let answer = try await MKDirections(request: request).calculateETA()
            let estimate = TravelEstimate(
                seconds: answer.expectedTravelTime,
                mode: mode,
                departure: answer.expectedDepartureDate
            )
            ways[way] = TravelCache.Answer(fetched: .now, estimate: estimate)
            save()
            return estimate
        } catch {
            return nil
        }
    }
}

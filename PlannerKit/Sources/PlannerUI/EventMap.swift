import MapKit
import PlannerCore
import SwiftUI

/// The map of the place an event's location resolved to; a click opens it in Apple Maps. Under it the travel
/// time, when that setting is on; the event's own travel plan is among the rows of its form. The one view that
/// imports MapKit, for SwiftUI's `Map`; searching and directions stay in `MapStore`.
internal struct EventMap: View {
    private static let height = 120.0
    private static let radius = 10.0
    /// Metres the map shows around the place.
    private static let span = 800.0

    internal let place: MapPlace
    /// The id of the entry, which its travel plan is kept by.
    internal let entryID: String
    internal let start: Date
    internal let isAllDay: Bool
    /// The location of the event before this one on its day, which the way can start at.
    internal let previous: String?

    @AppStorage(TravelEstimate.isOnKey)
    private var showsTravel = false
    @AppStorage(SavedPlace.startKey)
    private var usualStart = SavedPlace.currentLocation
    @AppStorage(SavedPlace.defaultsKey)
    private var storedPlaces = Data()
    @AppStorage(TravelMode.defaultsKey)
    private var mode = TravelMode.car
    @AppStorage(TravelPlan.earlyKey)
    private var defaultEarly = 0
    @AppStorage(TravelPlan.defaultsKey)
    private var plans = Data()
    @State private var travel: Travel?

    private var center: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: place.coordinate.latitude, longitude: place.coordinate.longitude)
    }

    private var region: MKCoordinateRegion {
        MKCoordinateRegion(center: center, latitudinalMeters: Self.span, longitudinalMeters: Self.span)
    }

    /// Everything the travel time depends on: it is asked again when any of it changes.
    private var settings: [String] {
        [
            place.name, usualStart, mode.rawValue, previous ?? "",
            "\(showsTravel) \(start) \(isAllDay) \(defaultEarly) \(storedPlaces.hashValue) \(plans.hashValue)",
        ]
    }

    internal var body: some View {
        if let link = place.mapsLink {
            Link(destination: link) {
                Map(initialPosition: .region(region), interactionModes: []) {
                    Marker(place.name, coordinate: center)
                }
                .frame(height: Self.height)
                .clipShape(.rect(cornerRadius: Self.radius))
                // The click is the link's.
                .allowsHitTesting(false)
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            // A map keeps its first position: another place is another map.
            .id(place)
            .accessibilityLabel("Open \(place.name) in Maps")
            .task(id: settings) {
                // What the map said before, at once; then what it says now.
                if let saved = await Travel.saved(
                    to: place,
                    entryID: entryID,
                    start: start,
                    isAllDay: isAllDay,
                    previous: previous
                ) {
                    travel = saved
                }
                travel = await Travel.lookup(
                    to: place,
                    entryID: entryID,
                    start: start,
                    isAllDay: isAllDay,
                    previous: previous
                )
            }
        }
        if let travel {
            TravelLabel(travel: travel)
                // On as many lines as it takes: the popover is narrow.
                .multilineTextAlignment(.leading)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

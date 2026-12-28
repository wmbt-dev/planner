import PlannerCore
import SwiftUI

/// The settings section for the travel time to an event: the switch, the places the way can start at, which of
/// them it usually does, how early to be there and by what.
internal struct TravelSection: View {
    private static let nameWidth = 110.0

    @AppStorage(TravelEstimate.isOnKey)
    private var isOn = false
    @AppStorage(SavedPlace.defaultsKey)
    private var stored = Data()
    @AppStorage(SavedPlace.startKey)
    private var start = SavedPlace.currentLocation
    @AppStorage(TravelMode.defaultsKey)
    private var mode = TravelMode.car
    @AppStorage(TravelPlan.earlyKey)
    private var early = 0

    private var places: Binding<[SavedPlace]> {
        Binding { SavedPlace.all(in: stored) } set: { stored = SavedPlace.data($0) }
    }

    @ViewBuilder private var placeRows: some View {
        ForEach(places) { $place in
            HStack {
                TextField("Name", text: $place.name, prompt: Text("Name"))
                    .frame(width: Self.nameWidth)
                TextField("Address", text: $place.address, prompt: Text("Address"))
                Button("Remove", systemImage: "minus.circle", role: .destructive) {
                    places.wrappedValue.removeAll { $0.id == place.id }
                }
                .labelStyle(.iconOnly)
                .buttonStyle(.borderless)
            }
            .labelsHidden()
            .autocorrectionDisabled()
        }
        Button("Add Place") {
            places.wrappedValue.append(SavedPlace(name: "", address: ""))
        }
        // Apple Maps does not share its own Home with apps.
        Button("Add Where I Am Now") {
            Task {
                if let point = await WeatherModel.shared.coordinate(),
                    let address = await Travel.address(at: point) {
                    places.wrappedValue.append(SavedPlace(name: "Here", address: address))
                }
            }
        }
    }

    internal var body: some View {
        Section {
            Toggle("Travel Time", isOn: $isOn)
            if isOn {
                placeRows
                Picker("From", selection: $start) {
                    Text("Current Location").tag(SavedPlace.currentLocation)
                    ForEach(places.wrappedValue.filter(\.isUsable)) { place in
                        Text(place.name).tag(place.name)
                    }
                }
                Picker("Arrive", selection: $early) {
                    ForEach(TravelPlan.earlyOptions, id: \.self) { minutes in
                        Text(TravelPlan.earlyTitle(minutes)).tag(minutes)
                    }
                }
                Picker("By", selection: $mode) {
                    ForEach(TravelMode.allCases, id: \.self) { mode in
                        Text(mode.title).tag(mode)
                    }
                }
            }
        } footer: {
            Text("""
                Shows how long it takes to get to an event with a location, and when to leave. \
                Current Location asks for your location. \
                Each event can start somewhere else, such as the event before it, and set its own time to \
                arrive and transport.
                """)
        }
    }
}

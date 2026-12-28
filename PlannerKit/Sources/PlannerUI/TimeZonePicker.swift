import SwiftUI

/// Picks the time zone of an event from a menu of regions, or none for a floating event.
internal struct TimeZonePicker: View {
    @Binding internal var zoneID: String?

    internal var body: some View {
        LabeledContent("Time Zone") {
            Menu(zoneID.map(TimeZoneRegions.name) ?? "Floating") {
                Picker("Time Zone", selection: $zoneID) {
                    Text("Floating")
                        .tag(String?.none)
                    Text(TimeZoneRegions.name(TimeZone.current.identifier))
                        .tag(Optional(TimeZone.current.identifier))
                }
                .pickerStyle(.inline)
                .labelsHidden()
                TimeZoneRegions(zoneID: $zoneID)
            }
        }
    }
}

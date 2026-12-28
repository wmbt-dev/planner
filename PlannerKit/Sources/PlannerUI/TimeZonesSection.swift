import PlannerCore
import SwiftUI

/// The settings section for the extra time zones of the timeline: an ordered list, each with a short label.
internal struct TimeZonesSection: View {
    private static let labelWidth = 120.0

    @AppStorage(ExtraTimeZone.defaultsKey)
    private var stored = Data()

    private var zones: [ExtraTimeZone] {
        ExtraTimeZone.list(data: stored)
    }

    /// Nothing is picked in the menu; a pick adds the zone, once.
    private var added: Binding<String?> {
        Binding { nil } set: { id in
            if let id, !zones.contains(where: { $0.id == id }) {
                stored = ExtraTimeZone.data(zones + [ExtraTimeZone(id: id)])
            }
        }
    }

    internal var body: some View {
        Section {
            ForEach(Array(zones.enumerated()), id: \.element.id) { index, zone in
                // A row of its own making: labelled content stacks the field and the menu on an iPhone.
                HStack {
                    Text(TimeZoneRegions.name(zone.id))
                        .lineLimit(1)
                    Spacer()
                    TextField("Label", text: label(at: index), prompt: Text(zone.city))
                        .labelsHidden()
                        .multilineTextAlignment(.trailing)
                        .frame(maxWidth: Self.labelWidth)
                    Menu("Reorder or Remove", systemImage: "ellipsis.circle") {
                        Button("Move Up", systemImage: "arrow.up") { change { $0.swapAt(index, index - 1) } }
                            .disabled(index == 0)
                        Button("Move Down", systemImage: "arrow.down") { change { $0.swapAt(index, index + 1) } }
                            .disabled(index == zones.count - 1)
                        Button("Remove", systemImage: "trash", role: .destructive) { change { $0.remove(at: index) } }
                    }
                    .labelStyle(.iconOnly)
                    .fixedSize()
                }
            }
            Menu("Add Time Zone") {
                TimeZoneRegions(zoneID: added)
            }
        } header: {
            Text("Time Zones")
        } footer: {
            Text(
                "The timeline shows the hours of one zone under the local ones; with several, pick it from its "
                    + "name above them. The start of an event shows in each zone."
            )
        }
    }

    private func label(at index: Int) -> Binding<String> {
        Binding { zones[index].label } set: { new in change { $0[index].label = new } }
    }

    /// Saves the list after `edit`. The rows are from the list as it was, so an index past its end changes nothing.
    private func change(_ edit: (inout [ExtraTimeZone]) -> Void) {
        var list = zones
        edit(&list)
        stored = ExtraTimeZone.data(list)
    }
}

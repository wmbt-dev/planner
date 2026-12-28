import SwiftUI

/// A menu per region of the zones the system knows, such as "Europe"; a pick sets `zoneID`.
internal struct TimeZoneRegions: View {
    /// The zones by the part of their name before the slash.
    private static let regions = Dictionary(
        grouping: TimeZone.knownTimeZoneIdentifiers.filter { $0.contains("/") }
    ) { id in
        String(id.prefix { $0 != "/" })
    }

    @Binding internal var zoneID: String?

    internal var body: some View {
        ForEach(Self.regions.keys.sorted(), id: \.self) { region in
            Menu(region) {
                Picker(region, selection: $zoneID) {
                    ForEach(Self.regions[region] ?? [], id: \.self) { id in
                        Text(Self.name(id))
                            .tag(Optional(id))
                    }
                }
                .pickerStyle(.inline)
                .labelsHidden()
            }
        }
    }

    /// The identifier of a zone as the menus show it.
    internal static func name(_ id: String) -> String {
        id.replacing("_", with: " ")
    }
}

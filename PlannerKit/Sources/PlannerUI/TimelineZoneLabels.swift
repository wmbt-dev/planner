import PlannerCore
import SwiftUI

/// The name of the extra time zone above the hour labels, which have its hours under the local ones. With
/// more zones than one it is a menu to pick the one to show.
internal struct TimelineZoneLabels: View {
    /// Between the hour labels and the grid.
    internal static let gap = 8.0
    private static let smallest = 0.7
    private static let chevronGap = 2.0

    internal let zone: ExtraTimeZone
    /// Width of the hour labels.
    internal let width: Double

    @AppStorage(ExtraTimeZone.defaultsKey)
    private var stored = Data()
    @AppStorage(ExtraTimeZone.pickedKey)
    private var picked = ""

    private var title: some View {
        Text(zone.title)
            .font(.caption2.weight(.semibold))
            .foregroundStyle(.secondary)
            .lineLimit(1)
            .minimumScaleFactor(Self.smallest)
    }

    internal var body: some View {
        let zones = ExtraTimeZone.list(data: stored)
        Group {
            if zones.count > 1 {
                Menu {
                    Picker("Time Zone", selection: Binding { zone.id } set: { picked = $0 }) {
                        ForEach(zones) { other in
                            Text(other.title).tag(other.id)
                        }
                    }
                    .pickerStyle(.inline)
                } label: {
                    HStack(spacing: Self.chevronGap) {
                        title
                        Image(systemName: "chevron.down")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                            .accessibilityHidden(true)
                    }
                }
                .menuStyle(.button)
                .buttonStyle(.plain)
                .menuIndicator(.hidden)
                .help("Pick the time zone to show")
            } else {
                title
                    .help(zone.id.replacing("_", with: " "))
            }
        }
        .frame(width: width - Self.gap, alignment: .trailing)
        .accessibilityLabel("Time zone \(zone.title)")
    }
}

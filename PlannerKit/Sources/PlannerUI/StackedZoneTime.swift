import PlannerCore
import SwiftUI

/// Puts the time in the extra zone under a local time, smaller and paler: where an iPhone has no room for
/// the zone at the right. Takes no room of its own.
internal struct StackedZoneTime: ViewModifier {
    private static let scale = 0.85

    internal let zone: ExtraTimeZone?
    internal let instant: Date

    internal func body(content: Content) -> some View {
        content.overlay(alignment: .topTrailing) {
            if let zone {
                // Under an unseen copy of the local time, which is exactly as tall.
                VStack(alignment: .trailing, spacing: 0) {
                    content
                        .hidden()
                        .accessibilityHidden(true)
                    time(in: zone)
                }
                .fixedSize()
            }
        }
    }

    private func time(in zone: ExtraTimeZone) -> some View {
        // The hour alone where the zone is whole hours away, to stay as narrow as the local time.
        Text(zone.time(at: instant, minutes: zone.mark(at: instant).minute != 0))
            .font(.caption2)
            .monospacedDigit()
            .foregroundStyle(.tertiary)
            .lineLimit(1)
            .fixedSize()
            .scaleEffect(Self.scale, anchor: .topTrailing)
            .accessibilityLabel("\(zone.title) \(zone.time(at: instant, minutes: true))")
    }
}

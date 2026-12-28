import PlannerCore
import SwiftUI

/// Hour labels and grid lines. Each row's identity is its hour, which `DayTimelineView` scrolls to.
internal struct TimelineHourLines: View {
    private static let secondsPerHour = 3_600.0
    private static let labelGap = TimelineZoneLabels.gap
    /// Rows start this far above their line, so scrolling to an hour shows its whole label.
    private static let labelInset = 12.0
    private static let halfLineOpacity = 0.5
    private static let half = 0.5

    internal let scale: DayScale
    internal let hourCount: Int
    internal let labelWidth: Double
    /// The extra time zone, whose hours stand under the local ones.
    internal let zone: ExtraTimeZone?

    internal var body: some View {
        VStack(spacing: 0) {
            ForEach(0..<hourCount, id: \.self) { hour in
                HStack(spacing: Self.labelGap) {
                    let instant = scale.dayStart.addingTimeInterval(Double(hour) * Self.secondsPerHour)
                    // On the hour, so the hour alone: "9 AM" or "09".
                    Text(instant, format: .dateTime.hour())
                        .font(.caption2)
                        .monospacedDigit()
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                        .fixedSize()
                        .modifier(StackedZoneTime(zone: zone, instant: instant))
                        .frame(width: labelWidth - Self.labelGap, alignment: .trailing)
                    VStack {
                        Divider()
                    }
                    // The half-hour line, lighter and without a label. A rectangle: a divider here takes the
                    // direction of the row around it, stands upright and cannot be seen.
                    .overlay {
                        Rectangle()
                            .fill(.separator.opacity(Self.halfLineOpacity))
                            .frame(height: 1)
                            .offset(y: scale.hourHeight * Self.half)
                    }
                }
                // Zero height centres the label on the line.
                .frame(height: 0)
                .padding(.top, Self.labelInset)
                .frame(height: scale.hourHeight, alignment: .top)
            }
        }
        .padding(.top, -Self.labelInset)
    }
}

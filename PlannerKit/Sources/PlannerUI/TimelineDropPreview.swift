import PlannerCore
import SwiftUI

/// Outline with the snapped start time, drawn where the dragged entry would land.
internal struct TimelineDropPreview: View {
    private static let cornerRadius = 8.0
    private static let lineWidth = 2.0
    private static let padding = 4.0

    internal let drag: TimelineDrag
    internal let scale: DayScale
    internal let day: DateInterval

    internal var body: some View {
        // One drag serves every day on screen; a resize names its own day, which is the only one to draw it.
        if let target = drag.target, day.contains(target.start) {
            Text(drag.labelsEnd ? target.end : target.start, style: .time)
                .font(.caption.bold())
                .foregroundStyle(.secondary)
                .padding(Self.padding)
                .frame(maxWidth: .infinity, alignment: .topLeading)
                .frame(height: scale.height(for: target.duration), alignment: .topLeading)
                .background {
                    RoundedRectangle(cornerRadius: Self.cornerRadius)
                        .strokeBorder(.secondary, lineWidth: Self.lineWidth)
                }
                .offset(y: scale.offset(for: target.start))
                .allowsHitTesting(false)
        }
    }
}

import PlannerCore
import SwiftUI

/// Strips on the top and bottom edge of an event block: dragging one changes when the event starts or ends.
/// An edge that lies on another day has no strip.
internal struct EntryResizeHandles: View {
    private static let grip = 5.0
    private static let secondsPerMinute = 60.0

    internal let entry: TimelineEntry
    internal let content: TimelineContent
    internal let model: DayModel
    internal let drag: TimelineDrag

    private var scale: DayScale {
        content.scale
    }

    private var day: DateInterval {
        content.day
    }

    internal var body: some View {
        if entry.kind == .event, !entry.isAllDay, let interval = entry.interval {
            VStack(spacing: 0) {
                if interval.start >= day.start {
                    handle(of: interval, movingStart: true)
                }
                Spacer(minLength: 0)
                if interval.end <= day.end {
                    handle(of: interval, movingStart: false)
                }
            }
            .accessibilityHidden(true)
        }
    }

    private func handle(of interval: DateInterval, movingStart: Bool) -> some View {
        Color.clear
            .frame(height: Self.grip)
            .contentShape(.rect)
            #if os(macOS)
            .pointerStyle(.rowResize)
            #endif
            .gesture(
                DragGesture()
                    .onChanged { gesture in
                        let target = target(of: interval, movingStart: movingStart, by: gesture.translation.height)
                        drag.show(target, labelsEnd: !movingStart)
                    }
                    .onEnded { gesture in
                        drag.show(nil)
                        let target = target(of: interval, movingStart: movingStart, by: gesture.translation.height)
                        if target != interval {
                            model.resize(entry, to: target)
                        }
                    }
            )
    }

    private func target(of interval: DateInterval, movingStart: Bool, by distance: Double) -> DateInterval {
        let edge = scale.offset(for: movingStart ? interval.start : interval.end)
        let date = scale.date(atOffset: edge + distance, snapMinutes: TimelineDrag.snapMinutes)
        return resized(
            interval,
            movingStart: movingStart,
            to: min(max(date, day.start), day.end),
            minimum: Double(TimelineDrag.snapMinutes) * Self.secondsPerMinute
        )
    }
}

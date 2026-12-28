import PlannerCore
import SwiftUI

/// Data for the canvas previews and for measuring performance.
@MainActor
internal enum TimelinePreviews {
    private static let secondsPerMinute = 60.0
    private static let minutesPerDay = 1_440
    private static let entryCount = 300
    /// Steps that share no factor with the day, so starts and lengths spread out but stay the same every run.
    private static let startStep = 37
    private static let lengthStep = 25
    private static let shortest = 15
    private static let lengthRange = 90
    private static let reminderEvery = 5
    private static let previewHourHeight = 72.0
    private static let columnCount = 3
    internal static let columnsHeight = 160.0

    /// A day with a few hundred overlapping entries.
    internal static var stress: DayModel {
        let model = DayModel()
        let midnight = Calendar.current.startOfDay(for: model.day)
        model.entries = (0..<entryCount).map { index in
            let start = index * startStep % (minutesPerDay - lengthRange - shortest)
            let length = shortest + index * lengthStep % lengthRange
            return TimelineEntry(
                id: "stress-\(index)",
                title: "Entry \(index)",
                kind: index.isMultiple(of: reminderEvery) ? .reminder : .event,
                interval: DateInterval(
                    start: midnight.addingTimeInterval(Double(start) * secondsPerMinute),
                    duration: Double(length) * secondsPerMinute
                ),
                calendarIDs: [model.calendars[index % model.calendars.count].id]
            )
        }
        return model
    }

    /// Three overlapping blocks with hand-made placements, one per column.
    internal static func columns(model: DayModel) -> [TimelineBlock] {
        let content = TimelineContent(model: model, day: model.day, calendar: .current, hourHeight: previewHourHeight)
        return (0..<columnCount).map { column in
            let interval = DateInterval(
                start: content.day.start.addingTimeInterval(Double(column * shortest) * secondsPerMinute),
                duration: Double(lengthRange) * secondsPerMinute
            )
            let entry = TimelineEntry(
                id: "column-\(column)",
                title: "Column \(column)",
                interval: interval,
                calendarIDs: [model.calendars[column].id]
            )
            return TimelineBlock(
                item: TimelineItem(entry: entry, calendars: model.calendars, activeIDs: []),
                interval: interval,
                placement: ColumnPlacement(entryID: entry.id, column: column, columnCount: columnCount),
                scale: content.scale,
                day: content.day
            )
        }
    }
}

#Preview("Day") {
    DayTimelineView(model: DayModel())
}

#Preview("300 entries") {
    DayTimelineView(model: TimelinePreviews.stress)
}

#Preview("Overlap columns") {
    let model = DayModel()
    TimelineColumnsLayout(height: TimelinePreviews.columnsHeight) {
        ForEach(TimelinePreviews.columns(model: model)) { block in
            EntryBlockView(block: block, offersJoin: false, isSelected: false, model: model, drag: TimelineDrag())
                .layoutValue(key: TimelineColumnsLayout.Block.self, value: block)
        }
    }
    .padding()
}

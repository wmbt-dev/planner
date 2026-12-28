import PlannerCore
import SwiftUI

/// Day headers and the untimed strip above the hour grid. Not a scroll view: it draws the days the grid's
/// sideways scroll is at, shifted as far as the grid is.
internal struct TimelineTop: View {
    private static let edgePadding = 12.0
    private static let zonePadding = 4.0

    internal let model: DayModel
    internal let drag: TimelineDrag
    internal let labelWidth: Double
    /// The extra time zone, whose hours stand under the local ones.
    internal let zone: ExtraTimeZone?
    /// Day columns on screen once the scroll rests.
    internal let columnCount: Int
    @Binding internal var place: TimeScrollPlace

    @Environment(\.calendar)
    private var calendar

    internal var body: some View {
        // One more than fit: the first is partly scrolled off while the last comes in.
        let days = (0...columnCount).map { model.mode.scrollStart(at: $0, from: place.first, calendar: calendar) }
        let activeIDs = model.effectiveSet?.calendarIDs ?? []
        let strips = days.map { day in
            model.visible(on: day)
                .filter { $0.interval == nil || $0.isAllDay }
                .map { TimelineItem(entry: $0, calendars: model.calendars, activeIDs: activeIDs) }
        }
        if columnCount > 1 {
            TimelineDayHeaders(days: days, model: model, width: place.width, shift: place.shift)
                .padding(.leading, labelWidth)
                // Beside the day headers, in the room above the hour labels.
                .background(alignment: .leading) {
                    if let zone {
                        TimelineZoneLabels(zone: zone, width: labelWidth)
                    }
                }
                .padding(.trailing, Self.edgePadding)
        } else if let zone {
            // A single day has no headers: the name gets a row of its own.
            TimelineZoneLabels(zone: zone, width: labelWidth)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.vertical, Self.zonePadding)
        }
        if strips.contains(where: { !$0.isEmpty }) {
            TimelineStrip(
                columns: strips,
                model: model,
                drag: drag,
                labelWidth: labelWidth,
                trailingPadding: Self.edgePadding,
                place: place
            )
        }
    }
}

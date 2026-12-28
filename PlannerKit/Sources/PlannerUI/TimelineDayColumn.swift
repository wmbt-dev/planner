import PlannerCore
import SwiftUI

/// One day of the hour grid. A view of its own, so a scroll past it does not derive its content again.
internal struct TimelineDayColumn: View {
    internal let model: DayModel
    internal let day: Date
    internal let hourHeight: Double
    internal let drag: TimelineDrag

    @Environment(\.calendar)
    private var calendar

    internal var body: some View {
        TimelineRail(
            content: TimelineContent(model: model, day: day, calendar: calendar, hourHeight: hourHeight),
            model: model,
            drag: drag
        )
        // A day with no timed entries would get no width.
        .frame(maxWidth: .infinity)
        .background(alignment: .leading) {
            Rectangle()
                .fill(.separator)
                .frame(width: 1)
        }
    }
}

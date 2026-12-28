import PlannerCore
import SwiftUI

/// Six weeks as a grid of days, each with as many of its entries as fit. The weeks scroll up and down
/// without an end; the days outside the month in the title are dimmed.
internal struct MonthGridView: View {
    private static let headerPadding = 6.0
    private static let otherMonthOpacity = 0.5

    internal let model: DayModel

    @Environment(\.calendar)
    private var calendar
    // Nothing takes a drop here; the chips need a drag to report to.
    @State private var drag = TimelineDrag()

    private var weekdayNames: [String] {
        let names = calendar.shortStandaloneWeekdaySymbols
        let first = calendar.firstWeekday - 1
        return Array(names[first...] + names[..<first])
    }

    internal var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 0) {
                ForEach(Array(weekdayNames.enumerated()), id: \.offset) { _, name in
                    Text(name)
                        .font(.caption.weight(.medium))
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity)
                        .accessibilityHidden(true)
                }
            }
            .padding(.vertical, Self.headerPadding)
            TimeScrollView(
                model: model,
                axes: .vertical,
                perScreen: ViewMode.monthRows,
                place: nil,
                fillsAcross: false,
                item: week
            )
        }
        .background(.background)
    }

    private func week(from start: Date) -> some View {
        let activeIDs = model.effectiveSet?.calendarIDs ?? []
        return VStack(spacing: 0) {
            Divider()
            HStack(spacing: 0) {
                ForEach(ViewMode.week.days(from: start, calendar: calendar), id: \.self) { date in
                    let isInTitle = calendar.isDate(date, equalTo: model.day, toGranularity: .month)
                    MonthDayCell(
                        date: date,
                        items: model.visible(on: date).map { entry in
                            TimelineItem(entry: entry, calendars: model.calendars, activeIDs: activeIDs)
                        },
                        model: model,
                        drag: drag
                    )
                    .equatable()
                    .opacity(isInTitle ? 1 : Self.otherMonthOpacity)
                }
            }
        }
    }
}

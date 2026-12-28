import PlannerCore
import SwiftUI

/// Years as twelve small months each, with a dot for each event. The years scroll up and down without an end.
/// A click on a day opens it, on a month's name the month.
internal struct YearView: View {
    private static let monthWidth = 240.0
    private static let spacing = 32.0

    internal let model: DayModel

    @Environment(\.calendar)
    private var calendar

    internal var body: some View {
        ScrollViewReader { proxy in
            years
                // Opens with the month of the day in focus in the middle, not on January.
                .task {
                    if let month = calendar.dateInterval(of: .month, for: model.day)?.start {
                        proxy.scrollTo(month, anchor: .center)
                    }
                }
        }
        // Seven columns cannot hold larger digits.
        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
        // The toolbar has no background of its own: without this the months scroll on behind it and the title.
        .clipped()
        .background(.background)
    }

    private var years: some View {
        // No fixed size: how tall a year is depends on how many months fit side by side.
        TimeScrollView(model: model, axes: .vertical, perScreen: nil, place: nil, fillsAcross: false) { year in
            VStack(alignment: .leading, spacing: Self.spacing) {
                // The large title names only the year at the top.
                Text(year, format: .dateTime.year())
                    .font(.title2.weight(.semibold))
                    .accessibilityAddTraits(.isHeader)
                LazyVGrid(
                    columns: [GridItem(.adaptive(minimum: Self.monthWidth), spacing: Self.spacing, alignment: .top)],
                    spacing: Self.spacing
                ) {
                    ForEach(monthsOfYear(containing: year, calendar: calendar), id: \.self) { month in
                        YearMonth(
                            month: month,
                            shown: calendar.isDate(model.day, equalTo: month, toGranularity: .month) ? model.day : nil,
                            colors: colors(in: month),
                            onPickMonth: { model.open(month, in: .month) },
                            onPick: { model.open($0, in: .day) }
                        )
                        .equatable()
                        .id(month)
                    }
                }
            }
            .padding()
        }
    }

    private func colors(in month: Date) -> [Date: [Color]] {
        let dotted = daysOfMonth(containing: month, calendar: calendar).compactMap { date in
            let colors = model.eventColors(on: date)
            return colors.isEmpty ? nil : (date, colors)
        }
        return Dictionary(dotted) { first, _ in first }
    }
}

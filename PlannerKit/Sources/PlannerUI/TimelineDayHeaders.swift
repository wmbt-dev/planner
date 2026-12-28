import SwiftUI

/// The weekday and number of each day above its column of the hour grid. A click opens the day alone.
internal struct TimelineDayHeaders: View {
    private static let verticalPadding = 6.0
    private static let weatherSpacing = 2.0
    private static let edgePadding = 8.0
    /// The least column width that has room for the weather beside the date.
    private static let wideColumn = 96.0

    internal let days: [Date]
    internal let model: DayModel
    /// Width of a day column of the grid below.
    internal let width: Double
    /// Points of the first day that the grid has scrolled off its leading edge.
    internal let shift: Double

    @Environment(\.calendar)
    private var calendar

    internal var body: some View {
        HStack(alignment: .top, spacing: 0) {
            ForEach(days, id: \.self) { day in
                let isToday = calendar.isDateInToday(day)
                Button {
                    model.open(day, in: .day)
                } label: {
                    label(day, isToday: isToday)
                        .frame(width: width)
                        .padding(.vertical, Self.verticalPadding)
                        .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(
                    (isToday ? "Today, " : "") + day.formatted(.dateTime.weekday(.wide).day().month(.wide))
                        + (WeatherModel.shared.forecast(on: day).map { ", " + $0.spoken() } ?? "")
                )
            }
        }
        .offset(x: -shift)
        // From zero: the fixed widths must not become the least width of the window.
        .frame(minWidth: 0, maxWidth: .infinity, alignment: .leading)
        .clipped()
    }

    /// The weekday over the day's number.
    private func date(_ day: Date, isToday: Bool, alignment: HorizontalAlignment) -> some View {
        VStack(alignment: alignment, spacing: 0) {
            Text(day, format: .dateTime.weekday(.abbreviated))
                .font(.caption)
                .fontWeight(.semibold)
                .textCase(.uppercase)
                .foregroundStyle(isToday ? AnyShapeStyle(.tint) : AnyShapeStyle(.secondary))
            Text(day, format: .dateTime.day())
                .font(.title2)
                .fontWeight(isToday ? .bold : .regular)
                .foregroundStyle(isToday ? AnyShapeStyle(.tint) : AnyShapeStyle(.primary))
        }
        .lineLimit(1)
    }

    /// The date at the leading edge with the weather in the other corner, or one over the other in a narrow column.
    @ViewBuilder
    private func label(_ day: Date, isToday: Bool) -> some View {
        if width >= Self.wideColumn {
            HStack(alignment: .top, spacing: 0) {
                date(day, isToday: isToday, alignment: .leading)
                Spacer(minLength: 0)
                WeatherBadge(day: day, isStacked: true)
                    .fixedSize()
            }
            .padding(.horizontal, Self.edgePadding)
        } else {
            VStack(spacing: Self.weatherSpacing) {
                date(day, isToday: isToday, alignment: .center)
                WeatherBadge(day: day)
            }
        }
    }
}

import SwiftUI

/// The large title: the day, the range of days, the month or the year on screen.
internal struct ModeTitle: View {
    private static let smallestScale = 0.6

    internal let model: DayModel
    @Environment(\.horizontalSizeClass)
    private var sizeClass

    internal var body: some View {
        // The reminders cover a narrow screen, and name themselves.
        if !model.remindersPane.isShown || sizeClass != .compact {
            dates
        }
    }

    @ViewBuilder private var dates: some View {
        switch model.mode {
        case .agenda, .day:
            HStack {
                DateTitle(date: model.day, fields: .dateTime.weekday(.wide).day().month(.wide).year())
                Spacer(minLength: 0)
                WeatherBadge(day: model.day, isStacked: true, isLarge: true)
                    .fixedSize()
                    // No height of its own: a day with a forecast must not make the title row taller than one without.
                    .frame(height: 0)
            }

        case .threeDays, .twoDays, .week:
            let days = model.shownDays
            Text((days.first ?? model.day)..<(days.last ?? model.day), format: .interval.day().month(.wide).year())
                .lineLimit(1)
                .minimumScaleFactor(Self.smallestScale)
                .accessibilityAddTraits(.isHeader)

        case .month:
            DateTitle(date: model.day, fields: .dateTime.month(.wide).year())

        case .year:
            DateTitle(date: model.day, fields: .dateTime.year())
        }
    }
}

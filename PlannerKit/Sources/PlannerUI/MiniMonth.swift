import PlannerCore
import SwiftUI

/// A compact month: today's number in the accent colour, a filled circle around the day on screen (accent-coloured
/// when that day is today), a dot for each event.
internal struct MiniMonth: View {
    private static let weekLength = 7
    private static let doubleTap = 2
    private static let rowSpacing = 0.0
    /// Lifts the number and dots: a digit has empty line height above it, so centred by frame they look low.
    private static let smallestScale = 0.7
    // Mac text is smaller than iPhone text at the default size, so the circle and rows are too.
    #if os(macOS)
    private static let baseCircle = 32.0
    private static let baseRow = 32.0
    private static let baseHalfNumber = 9.0
    // No lift: the dots weigh little, so a lifted block reads as a number sitting high.
    private static let opticalLift = 0.0
    #else
    private static let baseCircle = 36.0
    private static let baseRow = 36.0
    private static let baseHalfNumber = 10.0
    private static let opticalLift = 2.0
    #endif

    private static let columnGaps = 12.0
    private static let half = 2.0
    private static let otherMonthOpacity = 0.35

    /// The day on screen in the timeline.
    internal let day: Date
    /// Any date in the month shown, which can differ from the month of `day`.
    @Binding internal var month: Date
    /// The colour of each event on a day.
    internal let eventColors: (Date) -> [Color]
    /// Set where the month cannot be turned: its name becomes a button and the arrows go.
    internal var onPickMonth: (() -> Void)?
    /// Called by a double click on the name of a month that can be turned.
    internal var onToday: (() -> Void)?
    internal let onPick: (Date) -> Void

    @Environment(\.calendar)
    private var calendar
    @ScaledMetric(relativeTo: .body)
    private var circleSize = Self.baseCircle
    /// Shorter than the circle, so the circle almost touches the rows above and below.
    @ScaledMetric(relativeTo: .body)
    private var rowHeight = Self.baseRow
    @ScaledMetric(relativeTo: .body)
    private var buttonSize = 32.0
    /// Half the width of a two-digit day number.
    @ScaledMetric(relativeTo: .body)
    private var halfNumber = Self.baseHalfNumber
    @State private var width = 0.0

    /// How far the grid reaches past the title on each side, so that the numbers of the first and last column,
    /// which sit centred in their cells, line up with the title and the next-month button.
    private var outset: Double {
        max(0, (width - Double(Self.weekLength) * Self.half * halfNumber) / Self.columnGaps)
    }

    private var columns: [GridItem] {
        Array(repeating: GridItem(.flexible(), spacing: 0), count: Self.weekLength)
    }

    private var weekdayLetters: [String] {
        let letters = calendar.veryShortStandaloneWeekdaySymbols
        let first = calendar.firstWeekday - 1
        return Array(letters[first...] + letters[..<first])
    }

    internal var body: some View {
        VStack(spacing: Self.rowSpacing) {
            header
            Group {
                LazyVGrid(columns: columns, spacing: Self.rowSpacing) {
                    ForEach(Array(weekdayLetters.enumerated()), id: \.offset) { _, letter in
                        Text(letter)
                            .font(.caption.weight(.medium))
                            .foregroundStyle(.secondary)
                            .accessibilityHidden(true)
                    }
                }
                if onPickMonth == nil {
                    // Six weeks whatever the month, so every page is as tall; the neighbours' days fill them.
                    MonthPager(month: $month) { shown in
                        let first = ViewMode.month.firstDay(showing: shown, calendar: calendar)
                        days(ViewMode.month.days(from: first, calendar: calendar), of: shown)
                    }
                } else {
                    // The days of the month in whole weeks, with `nil` for each empty cell.
                    days(monthWeeks(containing: month, calendar: calendar).flatMap(\.self), of: month)
                }
            }
            .padding(.horizontal, -outset)
        }
        // shortcut: no focus ring in the month, so Tab moves through it unseen; give it arrow-key movement
        // and a ring on the shown day if keyboard use of the month matters.
        .focusEffectDisabled()
    }

    private var header: some View {
        HStack(spacing: 0) {
            if let onPickMonth {
                Button(action: onPickMonth) {
                    DateTitle(date: month, fields: .dateTime.month(.wide))
                        .font(.title2)
                }
                .buttonStyle(.plain)
                Spacer()
            } else {
                DateTitle(date: month, fields: .dateTime.month(.wide).year())
                    .font(.title2)
                    .onTapGesture(count: Self.doubleTap) { onToday?() }
                    .accessibilityAddTraits(.isButton)
                    .accessibilityAction(named: "Go to Today") { onToday?() }
                Spacer()
                stepButton("Previous month", systemImage: "chevron.backward", by: -1)
                stepButton("Next month", systemImage: "chevron.forward", by: 1)
                    // Centres the arrow over the last column's numbers.
                    .padding(.trailing, halfNumber - buttonSize / Self.half)
            }
        }
        .onGeometryChange(for: Double.self) { $0.size.width } action: { width = $0 }
    }

    private func stepButton(_ title: LocalizedStringKey, systemImage: String, by months: Int) -> some View {
        Button {
            month = calendar.date(byAdding: .month, value: months, to: month) ?? month
        } label: {
            Label(title, systemImage: systemImage)
                .labelStyle(.iconOnly)
                .font(.callout.weight(.semibold))
                .frame(width: buttonSize, height: buttonSize)
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .foregroundStyle(.secondary)
    }

    private func days(_ cells: [Date?], of month: Date) -> some View {
        LazyVGrid(columns: columns, spacing: Self.rowSpacing) {
            ForEach(Array(cells.enumerated()), id: \.offset) { _, date in
                if let date {
                    let isInMonth = calendar.isDate(date, equalTo: month, toGranularity: .month)
                    cell(date)
                        .opacity(isInMonth ? 1 : Self.otherMonthOpacity)
                } else {
                    Color.clear
                }
            }
        }
    }

    private func cell(_ date: Date) -> some View {
        let isToday = calendar.isDateInToday(date)
        let isShown = calendar.isDate(date, inSameDayAs: day)
        let colors = eventColors(date)
        // Alone in the circle, the number sits in its middle; the row's shared line would leave it high.
        let isAlone = isShown && colors.isEmpty
        return Button {
            onPick(date)
        } label: {
            VStack(spacing: 0) {
                number(of: date, isToday: isToday, isShown: isShown)
                if !isAlone {
                    // Calendar colours would vanish on the accent circle.
                    MonthDots(colors: isToday && isShown ? colors.map { _ in .white } : colors)
                }
            }
            .padding(.bottom, isAlone ? 0 : Self.opticalLift)
            .frame(maxWidth: .infinity)
            .frame(height: rowHeight)
            .background {
                if isShown {
                    Circle()
                        .fill(isToday ? AnyShapeStyle(.tint) : AnyShapeStyle(.primary))
                        .frame(width: circleSize, height: circleSize)
                }
            }
            .contentShape(.rect)
            // A sidebar blends colours into its material, which turns the circle grey and dims what is in it.
            .environment(\.backgroundMaterial, nil)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(
            (isToday ? "Today, " : "") + date.formatted(.dateTime.weekday(.wide).day().month(.wide))
        )
        .accessibilityValue(colors.isEmpty ? Text(verbatim: "") : Text("^[\(colors.count) event](inflect: true)"))
        .accessibilityAddTraits(isShown ? .isSelected : [])
    }

    private func number(of date: Date, isToday: Bool, isShown: Bool) -> some View {
        let shownColor = isToday ? AnyShapeStyle(.white) : AnyShapeStyle(.background)
        let restingColor = isToday ? AnyShapeStyle(.tint) : AnyShapeStyle(.primary)
        return Text(calendar.component(.day, from: date), format: .number)
            #if os(macOS)
            .font(.title3)
            #else
            .font(.body)
            #endif
            .fontWeight(isToday || isShown ? .bold : .regular)
            .foregroundStyle(isShown ? shownColor : restingColor)
            .lineLimit(1)
            .minimumScaleFactor(Self.smallestScale)
    }
}

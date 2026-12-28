import PlannerCore
import SwiftUI

/// One month of the year view, drawn in one piece: as a button per day, a year is thousands of views, and
/// building them made the scroll stutter. A click on a day opens it, on the month's name the month.
internal struct YearMonth: View, @MainActor Equatable {
    private static let weekLength = 7
    private static let half = 0.5
    private static let dotLimit = 3
    private static let dotSpacing = 1.5
    private static let plusWidth = 1.0
    // Mac text is smaller than iPhone text at the default size, so the rows and dots are too.
    #if os(macOS)
    private static let baseRow = 32.0
    private static let baseHalfNumber = 9.0
    private static let baseDot = 4.0
    private static let numberFont = Font.title3
    #else
    private static let baseRow = 36.0
    private static let baseHalfNumber = 10.0
    private static let baseDot = 5.0
    private static let numberFont = Font.body
    #endif

    /// Any date in the month.
    internal let month: Date
    /// The day on screen elsewhere, which gets a filled circle, when it is in this month.
    internal let shown: Date?
    /// The colour of each event on the days that have any.
    internal let colors: [Date: [Color]]
    internal let onPickMonth: () -> Void
    internal let onPick: (Date) -> Void

    @Environment(\.calendar)
    private var calendar
    @ScaledMetric(relativeTo: .body)
    private var rowHeight = Self.baseRow
    /// Half the width of a two-digit day number: the first and last column line up with the title's edges.
    @ScaledMetric(relativeTo: .body)
    private var halfNumber = Self.baseHalfNumber
    @ScaledMetric(relativeTo: .body)
    private var dotSize = Self.baseDot
    @ScaledMetric(relativeTo: .caption)
    private var letterHeight = 18.0

    private var weekdayLetters: [String] {
        let letters = calendar.veryShortStandaloneWeekdaySymbols
        let first = calendar.firstWeekday - 1
        return Array(letters[first...] + letters[..<first])
    }

    internal var body: some View {
        let weeks = monthWeeks(containing: month, calendar: calendar)
        VStack(alignment: .leading, spacing: 0) {
            Button(action: onPickMonth) {
                DateTitle(date: month, fields: .dateTime.month(.wide))
                    .font(.title2)
            }
            .buttonStyle(.plain)
            Canvas { context, size in
                draw(weeks, in: &context, width: size.width)
            }
            .frame(height: letterHeight + rowHeight * Double(weeks.count))
            .overlay {
                GeometryReader { geometry in
                    Color.clear
                        .contentShape(.rect)
                        .onTapGesture { spot in
                            if let date = date(at: spot, in: weeks, width: geometry.size.width) {
                                onPick(date)
                            }
                        }
                        .accessibilityAddTraits(.isButton)
                }
            }
            .accessibilityChildren {
                // Not the date itself as the id: the first day's is the month's, which the year view scrolls to.
                ForEach(weeks.flatMap(\.self).compactMap(\.self), id: \.timeIntervalSinceReferenceDate) { date in
                    Button(name(of: date)) { onPick(date) }
                }
            }
        }
    }

    /// The same month with the same dots draws the same: a load that changed other months leaves this one alone.
    internal static func == (lhs: Self, rhs: Self) -> Bool {
        lhs.month == rhs.month && lhs.shown == rhs.shown && lhs.colors == rhs.colors
    }

    private func name(of date: Date) -> String {
        let count = colors[date]?.count ?? 0
        return (calendar.isDateInToday(date) ? "Today, " : "")
            + date.formatted(.dateTime.weekday(.wide).day().month(.wide))
            + (count == 0 ? "" : ", \(count) " + (count == 1 ? "event" : "events"))
    }

    /// The points from the middle of one column to the next.
    private func step(width: Double) -> Double {
        (width - halfNumber / Self.half) / Double(Self.weekLength - 1)
    }

    private func date(at spot: CGPoint, in weeks: [[Date?]], width: Double) -> Date? {
        let step = step(width: width)
        guard step > 0 else {
            return nil
        }
        let column = Int(((spot.x - halfNumber) / step).rounded())
        let row = Int(((spot.y - letterHeight) / rowHeight).rounded(.down))
        guard weeks.indices.contains(row), weeks[row].indices.contains(column) else {
            return nil
        }
        return weeks[row][column]
    }

    private func draw(_ weeks: [[Date?]], in context: inout GraphicsContext, width: Double) {
        let step = step(width: width)
        for (column, letter) in weekdayLetters.enumerated() {
            let text = Text(letter)
                .font(.caption.weight(.medium))
                .foregroundStyle(.secondary)
            context.draw(text, at: CGPoint(x: halfNumber + Double(column) * step, y: letterHeight * Self.half))
        }
        for (row, week) in weeks.enumerated() {
            for (column, date) in week.enumerated() {
                if let date {
                    let middle = CGPoint(
                        x: halfNumber + Double(column) * step,
                        y: letterHeight + (Double(row) + Self.half) * rowHeight
                    )
                    draw(date, at: middle, in: &context)
                }
            }
        }
    }

    private func draw(_ date: Date, at middle: CGPoint, in context: inout GraphicsContext) {
        let isToday = calendar.isDateInToday(date)
        let isShown = shown.map { calendar.isDate(date, inSameDayAs: $0) } ?? false
        let dots = colors[date] ?? []
        if isShown {
            let circle = CGRect(
                x: middle.x - rowHeight * Self.half,
                y: middle.y - rowHeight * Self.half,
                width: rowHeight,
                height: rowHeight
            )
            context.fill(Path(ellipseIn: circle), with: isToday ? .style(.tint) : .style(.primary))
        }
        let shownColor = isToday ? AnyShapeStyle(.white) : AnyShapeStyle(.background)
        let restingColor = isToday ? AnyShapeStyle(.tint) : AnyShapeStyle(.primary)
        let number = context.resolve(
            Text(calendar.component(.day, from: date), format: .number)
                .font(Self.numberFont)
                .fontWeight(isToday || isShown ? .bold : .regular)
                .foregroundStyle(isShown ? shownColor : restingColor)
        )
        // Alone in the circle, the number sits in its middle; otherwise every number of a row is on one line.
        guard !(isShown && dots.isEmpty) else {
            context.draw(number, at: middle)
            return
        }
        let height = number.measure(in: CGSize(width: rowHeight, height: rowHeight)).height
        context.draw(number, at: CGPoint(x: middle.x, y: middle.y - dotSize * Self.half))
        // Calendar colours would vanish on the accent circle.
        drawDots(
            isToday && isShown ? dots.map { _ in .white } : dots,
            at: CGPoint(x: middle.x, y: middle.y + height * Self.half),
            in: &context
        )
    }

    /// One dot per event. With more events than fit, a plus takes the last place.
    private func drawDots(_ dots: [Color], at middle: CGPoint, in context: inout GraphicsContext) {
        let hasMore = dots.count > Self.dotLimit
        let drawn = dots.prefix(hasMore ? Self.dotLimit - 1 : Self.dotLimit)
        let pitch = dotSize + Self.dotSpacing
        var left = middle.x - (Double(drawn.count + (hasMore ? 1 : 0)) * pitch - Self.dotSpacing) * Self.half
        let top = middle.y - dotSize * Self.half
        for color in drawn {
            let dot = CGRect(x: left, y: top, width: dotSize, height: dotSize)
            context.fill(Path(ellipseIn: dot), with: .color(color))
            left += pitch
        }
        if hasMore {
            let inset = (dotSize - Self.plusWidth) * Self.half
            var plus = Path()
            plus.addRect(CGRect(x: left, y: top + inset, width: dotSize, height: Self.plusWidth))
            plus.addRect(CGRect(x: left + inset, y: top, width: Self.plusWidth, height: dotSize))
            context.fill(plus, with: .color(.gray))
        }
    }
}

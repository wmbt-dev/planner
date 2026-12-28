import PlannerCore
import SwiftUI

/// The hour grid, one column per day: day headers and the untimed strip on top, entry blocks below.
/// The days scroll sideways without an end under hour labels that stay, the hours up and down.
public struct DayTimelineView: View {
    private static let secondsPerHour = 3_600.0
    private static let hoursPerDay = 24
    private static let edgePadding = 12.0

    private let model: DayModel
    @Environment(\.calendar)
    private var calendar
    @ScaledMetric private var hourHeight = 72.0
    @ScaledMetric private var labelWidth = 60.0
    @AppStorage(ExtraTimeZone.defaultsKey)
    private var storedZones = Data()
    @AppStorage(ExtraTimeZone.pickedKey)
    private var pickedZone = ""
    @AppStorage(DayHours.startKey)
    private var dayStart = DayHours.defaultStart
    @AppStorage(DayHours.endKey)
    private var dayEnd = DayHours.defaultEnd
    @State private var drag = TimelineDrag()
    @State private var position = ScrollPosition(edge: .top)
    /// Where the sideways scroll is. Only `TimelineTop` reads it, so a scroll redraws nothing else.
    @State private var place: TimeScrollPlace

    public var body: some View {
        let columnCount = model.shownDays.count
        let zone = ExtraTimeZone.timeline(data: storedZones, picked: pickedZone)
        // The hours of the extra zone take as much at the right as the local ones at the left.
        // Stacked, not a safe area inset: blocks must not scroll behind the strip and tint the title bar above it.
        VStack(spacing: 0) {
            top(zone: zone, columnCount: columnCount)
            // The hours scroll around the days, so they keep their position while days pass.
            ScrollView {
                TimeScrollView(
                    model: model, axes: .horizontal, perScreen: columnCount, place: $place, fillsAcross: false
                ) { day in
                    TimelineDayColumn(model: model, day: day, hourHeight: hourHeight, drag: drag)
                }
                // Another number of columns is another scroll, which opens on the day of the model.
                .id(model.mode)
                .padding(.leading, labelWidth)
                .background(alignment: .top) {
                    hourLines(zone: zone)
                }
                // Under the hour lines, and up through the padding to meet the column of the headers.
                .background {
                    today(columnCount: columnCount, radius: 0)
                        .padding(.top, -Self.edgePadding)
                }
                .padding(.trailing, Self.edgePadding)
                .padding(.vertical, Self.edgePadding)
            }
            // By offset, not by the id of an hour line: a scroll to an id is dropped when the line is not laid out yet.
            .scrollPosition($position)
            // Once it is laid out: on the Mac a scroll before the layout goes nowhere.
            .onScrollGeometryChange(for: Double.self) { geometry in
                min(geometry.contentSize.height, geometry.containerSize.height) > 0 ? geometry.containerSize.height : 0
            } action: { old, height in
                // Only when it first has a height: a window that is resized stays where it is.
                if old == 0, height > 0 {
                    position.scrollTo(y: openingOffset(viewport: height))
                }
            }
        }
        .background(.background)
    }

    /// Creates the canvas for `model`.
    public init(model: DayModel) {
        self.model = model
        _place = State(initialValue: TimeScrollPlace(first: model.firstShownDay))
    }

    /// Where to open, see `DayHours.openingHour`: with now in the middle when today is on screen, else at the
    /// start of the day or its first timed entry.
    private func openingOffset(viewport: Double) -> Double {
        func hour(of date: Date) -> Double {
            date.timeIntervalSince(calendar.startOfDay(for: date)) / Self.secondsPerHour
        }
        let firstEntry = model.shownDays
            .flatMap(model.visible(on:))
            .compactMap { entry in entry.isAllDay ? nil : entry.interval.map { hour(of: $0.start) } }
            .min()
        let top = DayHours.openingHour(
            now: model.shownDays.contains(where: calendar.isDateInToday) ? hour(of: .now) : nil,
            firstEntry: firstEntry,
            start: dayStart,
            end: dayEnd,
            visible: viewport / hourHeight
        )
        return top * hourHeight
    }

    private func top(zone: ExtraTimeZone?, columnCount: Int) -> some View {
        VStack(spacing: 0) {
            TimelineTop(
                model: model,
                drag: drag,
                labelWidth: labelWidth,
                zone: zone,
                columnCount: columnCount,
                place: $place
            )
        }
        .background {
            today(columnCount: columnCount, radius: TimelineToday.topRadius)
                .padding(.trailing, Self.edgePadding)
        }
        .contentShape(.rect)
        .modifier(AllDayDrop(model: model) { point in
            // The column under the pointer, as the grid below is scrolled.
            guard place.width > 0, point.x >= labelWidth else {
                return nil
            }
            let index = ((point.x - labelWidth + place.shift) / place.width).rounded(.down)
            return AllDayDrop.Target(
                day: model.mode.scrollStart(at: Int(index), from: place.first, calendar: calendar),
                minX: labelWidth + index * place.width - place.shift,
                width: place.width
            )
        })
    }

    private func today(columnCount: Int, radius: Double) -> some View {
        TimelineToday(model: model, labelWidth: labelWidth, columnCount: columnCount, radius: radius, place: $place)
    }

    private func hourLines(zone: ExtraTimeZone?) -> some View {
        TimelineHourLines(
            scale: DayScale(dayStart: calendar.startOfDay(for: model.day), hourHeight: hourHeight),
            hourCount: Self.hoursPerDay,
            labelWidth: labelWidth,
            zone: zone
        )
    }
}

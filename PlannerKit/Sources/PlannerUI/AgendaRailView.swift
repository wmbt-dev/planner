import PlannerCore
import SwiftUI

/// The day as an agenda rail: untimed strip on top, below it the timed entries in order with the free gaps named.
internal struct AgendaRailView: View {
    /// The same as on the hour grid.
    private static let joinLeadTime = 900.0
    private static let rowSpacing = 8.0
    private static let gap = 8.0
    private static let edgePadding = 12.0
    private static let lineWidth = 2.0
    private static let half = 0.5
    private static let zonePadding = 4.0

    internal let model: DayModel
    /// The day this page of the agenda shows.
    internal let day: Date
    @Environment(\.calendar)
    private var calendar
    /// Fits a time with AM or PM; the strip's label takes the same column.
    @ScaledMetric(relativeTo: .caption)
    private var labelWidth = 72.0
    @ScaledMetric(relativeTo: .caption)
    private var dotWidth = 14.0
    @AppStorage(ExtraTimeZone.defaultsKey)
    private var storedZones = Data()
    @AppStorage(ExtraTimeZone.pickedKey)
    private var pickedZone = ""
    @AppStorage(SummaryPrompt.briefDefaultsKey)
    private var showsBrief = false
    @State private var drag = TimelineDrag()
    /// Height of the scroll view, for the wombat under the last entry to sit in the middle of what is left.
    @State private var viewport = 0.0
    /// When to leave for the entries that have a way to them, by their id.
    @State private var leaves: [String: Date] = [:]

    /// The extra time zone, whose times stand under the local ones.
    private var zone: ExtraTimeZone? {
        ExtraTimeZone.timeline(data: storedZones, picked: pickedZone)
    }

    internal var body: some View {
        let visible = model.visible(on: day)
        let strip = visible.filter { $0.interval == nil || $0.isAllDay }.map(item)
        VStack(spacing: 0) {
            if showsBrief, calendar.isDateInToday(day) {
                AgendaBrief(model: model)
                    .padding([.horizontal, .bottom], Self.edgePadding)
            }
            if let zone {
                TimelineZoneLabels(zone: zone, width: labelWidth)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.vertical, Self.zonePadding)
            }
            if !strip.isEmpty {
                TimelineStrip(
                    columns: [strip],
                    model: model,
                    drag: drag,
                    labelWidth: labelWidth,
                    trailingPadding: Self.edgePadding
                )
                .modifier(AllDayDrop(model: model) { _ in AllDayDrop.Target(day: day, minX: 0, width: nil) })
            }
            ScrollView {
                TimelineView(.everyMinute) { context in
                    rows(of: visible, now: context.date)
                }
                .padding(.trailing, Self.edgePadding)
                .padding(.vertical, Self.edgePadding)
            }
            .onScrollGeometryChange(for: Double.self) { $0.containerSize.height } action: { viewport = $1 }
        }
        .background(.background)
    }

    @ViewBuilder
    private func rows(of visible: [TimelineEntry], now: Date) -> some View {
        let interval = calendar.dateInterval(of: .day, for: day) ?? DateInterval(start: day, duration: 0)
        let rows = agendaRailRows(visible, on: interval, now: now)
        if rows.isEmpty {
            Group {
                if let mood = WombatMood.forDay(visible) {
                    WombatEmptyState(mood)
                } else {
                    WombatEmptyState(.nothingPlanned, title: "No Timed Events", detail: "Nothing at a set hour.")
                }
            }
            // As tall as the scroll view less its padding, so the wombat sits in the middle of the pane.
            .containerRelativeFrame(.vertical) { height, _ in height - Self.edgePadding - Self.edgePadding }
        } else {
            VStack(spacing: 0) {
                rail(rows, now: now)
                // Today, once the last entry is behind the current time and no reminder is left to tick.
                if case .now = rows.last, !visible.contains(where: { $0.kind == .reminder && !$0.isCompleted }) {
                    WombatEmptyState(.nothingPlanned, title: "Nothing Else for Today", detail: "Enjoy the quiet.")
                        .frame(maxHeight: .infinity)
                }
            }
            .frame(minHeight: max(viewport - Self.edgePadding - Self.edgePadding, 0), alignment: .top)
        }
    }

    private func rail(_ rows: [AgendaRailRow], now: Date) -> some View {
        VStack(alignment: .leading, spacing: Self.rowSpacing) {
            ForEach(Array(rows.enumerated()), id: \.element.id) { index, row in
                switch row {
                case let .entry(entry):
                    entryRow(entry, among: rows, now: now)

                case let .free(gap):
                    // Free until it is time to leave for what comes next; not named when that leaves nothing.
                    let end = min(leave(after: index, in: rows) ?? gap.end, gap.end)
                    if end > gap.start {
                        Text("\((gap.start..<end).formatted(date: .omitted, time: .shortened)) free")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .padding(.leading, labelWidth + dotWidth + Self.gap)
                    }

                case .now:
                    nowRow(now)
                }
            }
        }
        // The rail itself, under the dots.
        .background(alignment: .leading) {
            Rectangle()
                .fill(.separator)
                .frame(width: Self.lineWidth)
                .padding(.leading, labelWidth + (dotWidth - Self.lineWidth) * Self.half)
                .accessibilityHidden(true)
        }
    }

    /// When to leave for the entry in the row after `index`, if there is a way to it.
    private func leave(after index: Int, in rows: [AgendaRailRow]) -> Date? {
        guard rows.indices.contains(index + 1), case let .entry(next) = rows[index + 1] else {
            return nil
        }
        return leaves[next.id]
    }

    private func item(_ entry: TimelineEntry) -> TimelineItem {
        TimelineItem(entry: entry, calendars: model.calendars, activeIDs: model.effectiveSet?.calendarIDs ?? [])
    }

    private func entryRow(_ entry: TimelineEntry, among rows: [AgendaRailRow], now: Date) -> some View {
        let item = item(entry)
        let previous = TravelPlan.previousLocation(
            before: entry.interval?.start ?? now,
            among: rows.compactMap { row in
                if case let .entry(other) = row {
                    return other
                }
                return nil
            },
            not: entry.id
        )
        return HStack(alignment: .firstTextBaseline, spacing: 0) {
            // The card says the whole range.
            timeLabel(entry.interval?.start ?? now)
                .foregroundStyle(.secondary)
                .accessibilityHidden(true)
            dot(filled: entry.kind == .event)
                .foregroundStyle(item.tint)
                .opacity(entry.isHidden ? Self.half : 1)
            AgendaRailCard(
                item: item,
                offersJoin: offersJoin(entry, now: now, leadTime: Self.joinLeadTime),
                isSelected: entry.id == model.selectedEntryID,
                model: model,
                drag: drag
            )
            .padding(.leading, Self.gap)
        }
        .modifier(
            TravelAbove(entry: entry, tint: item.tint, inset: Self.gap, previous: previous) { leave in
                AnyView(
                    HStack(alignment: .firstTextBaseline, spacing: 0) {
                        timeLabel(leave).foregroundStyle(.secondary)
                        // Hollow: the way to the event, not the event.
                        dot(filled: false).foregroundStyle(item.tint)
                    }
                )
            } onLeave: { leave in
                leaves[entry.id] = leave
            }
        )
    }

    private func nowRow(_ now: Date) -> some View {
        HStack(spacing: 0) {
            timeLabel(now)
                .fontWeight(.semibold)
            dot(filled: true)
            Rectangle()
                .frame(height: Self.lineWidth)
        }
        .foregroundStyle(.red)
        .accessibilityElement()
        .accessibilityLabel("Now, \(now.formatted(date: .omitted, time: .shortened))")
    }

    private func timeLabel(_ date: Date) -> some View {
        Text(date.formatted(date: .omitted, time: .shortened))
            .font(.caption)
            .monospacedDigit()
            .lineLimit(1)
            .modifier(StackedZoneTime(zone: zone, instant: date))
            .frame(width: labelWidth - Self.gap, alignment: .trailing)
            .padding(.trailing, Self.gap)
    }

    /// A dot on the rail; an outlined one hides the line behind it.
    private func dot(filled: Bool) -> some View {
        Image(systemName: filled ? "circle.fill" : "circle")
            .font(.caption)
            .background(.background, in: .circle)
            .frame(width: dotWidth)
            .accessibilityHidden(true)
    }
}

#Preview("Agenda rail") {
    AgendaRailView(model: DayModel(), day: .now)
}

import PlannerCore
import SwiftUI

/// The agenda: scrolls through all days, of which it holds the months around the ones on screen.
internal struct AgendaList: View {
    /// Where the rows on screen are. Not observed: it changes with every frame of a scroll.
    @MainActor
    private final class Layout {
        var frames: [AgendaRow.Key: CGRect] = [:]
        var height = 0.0

        deinit {
            // Nothing to release; SwiftLint's required_deinit wants it stated.
        }
    }

    private static let rowHeight = 28.0
    private static let itemSpacing = 12.0
    private static let largeTextTitleLines = 2
    private static let hiddenOpacity = 0.55
    private static let titleSpacing = 6.0
    private static let rowPadding = 4.0
    /// Longer than the list needs to put a row back in its place.
    private static let restoringTime = Duration.milliseconds(100)

    internal let model: DayModel
    /// Search text; when not empty, only entries whose title contains it are listed.
    internal let query: String
    /// Goes up with each press of Today.
    internal let todayTaps: Int
    internal let color: (TimelineEntry) -> Color
    /// Called when the user picks an entry.
    internal let onPick: () -> Void

    @Environment(\.dynamicTypeSize)
    private var typeSize
    @ScaledMetric(relativeTo: .callout)
    private var iconWidth = 16.0
    @State private var rows: [AgendaRow] = []
    @State private var position = ScrollPosition(idType: AgendaRow.Key.self)
    @State private var layout = Layout()
    @State private var isIdle = true
    /// The rows just changed, and the ones on screen are not yet back in place.
    @State private var isRestoring = false
    /// A day the list still has to scroll to, once it is loaded and laid out.
    @State private var pendingDay: Date?
    /// The day of the row the user tapped; the list stays put for it.
    @State private var tappedDay: Date?

    internal var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 0) {
                ForEach(rows) { row in
                    content(of: row)
                        // As wide as the list: scrolling to a narrower row would also move the list sideways.
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .onGeometryChange(for: CGRect.self) { proxy in
                            proxy.frame(in: .scrollView)
                        } action: { frame in
                            layout.frames[row.id] = frame
                        }
                        .onDisappear { layout.frames[row.id] = nil }
                }
            }
            .scrollTargetLayout()
            .padding(.horizontal)
        }
        .scrollPosition($position, anchor: .top)
        .onScrollPhaseChange { _, phase in
            isIdle = phase == .idle
            settle()
        }
        // A mouse wheel moves the list without a phase.
        .onScrollGeometryChange(for: Double.self) { $0.contentOffset.y } action: { _, _ in settle() }
        .onScrollGeometryChange(for: Double.self) { geometry in
            min(geometry.contentSize.height, geometry.containerSize.height) > 0 ? geometry.containerSize.height : 0
        } action: { _, height in
            layout.height = height
            scrollToPendingDay()
        }
        .onChange(of: model.agenda, initial: true) { settle() }
        .onChange(of: todayTaps) {
            pendingDay = model.day
            scrollToPendingDay()
        }
        // Stays in place under the search results, so it is where it was when the search ends.
        .opacity(query.isEmpty ? 1 : 0)
        .allowsHitTesting(query.isEmpty)
        .accessibilityHidden(!query.isEmpty)
        .overlay {
            if !query.isEmpty {
                results
            }
        }
        .onChange(of: model.day, initial: true) { _, newDay in
            if newDay != tappedDay {
                pendingDay = newDay
                scrollToPendingDay()
            }
            tappedDay = nil
        }
    }

    /// Entries whose title contains the search text, under their day. A plain list: the agenda's own keeps its
    /// place while rows come and go, which makes it jump when every keystroke changes them.
    @ViewBuilder private var results: some View {
        // shortcut: search covers only the months the agenda holds, search the store when older events matter.
        let found = rows.filter { row in
            row.item.entries.contains { $0.title.localizedStandardContains(query) }
                && (row.id.isHeader || row.entry?.title.localizedStandardContains(query) == true)
        }
        if found.isEmpty {
            WombatEmptyState(.noResults)
        } else {
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 0) {
                    ForEach(found) { content(of: $0) }
                }
                .padding(.horizontal)
            }
        }
    }

    @ViewBuilder
    private func content(of row: AgendaRow) -> some View {
        if row.id.isHeader {
            let title = title(of: row.item)
            HStack(alignment: .firstTextBaseline, spacing: Self.titleSpacing) {
                Text(title.name)
                    .fontWeight(.bold)
                    .textCase(.uppercase)
                Text(title.date)
                    .foregroundStyle(.secondary)
                if row.item.first == row.item.last {
                    WeatherBadge(day: row.item.first).frame(maxWidth: .infinity, alignment: .trailing)
                }
            }
            .font(.subheadline)
            .lineLimit(1)
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.isHeader)
            .padding(.top, Self.itemSpacing)
            .padding(.bottom, Self.titleSpacing)
        } else if let entry = row.entry {
            button(entry, on: row.item.first)
        } else {
            WombatEmptyState(.nothingPlanned, isRow: true)
                .font(.callout)
                .foregroundStyle(.secondary)
                .frame(minHeight: Self.rowHeight)
        }
    }

    /// Once the list stands still, takes over what the model holds now and asks for the months around the days shown.
    /// Rows that come or go above during a scroll would throw the list off.
    private func settle() {
        guard isIdle else {
            return
        }
        let newRows = model.agenda.flatMap(listRows)
        if newRows != rows {
            replaceRows(with: newRows)
            return
        }
        let days = layout.frames
            .filter { $0.value.maxY > 0 && $0.value.minY < layout.height }
            .map(\.key.day)
        if !isRestoring, pendingDay == nil, let first = days.min(), let last = days.max() {
            model.agendaShows(first...last)
        }
    }

    /// Changes the rows and keeps the first one on screen that remains where it is.
    private func replaceRows(with newRows: [AgendaRow]) {
        let remaining = Set(newRows.map(\.id))
        let anchor = layout.frames
            .filter { $0.value.minY >= 0 && $0.value.maxY < layout.height && remaining.contains($0.key) }
            .min { $0.value.minY < $1.value.minY }
        rows = newRows
        isRestoring = true
        Task {
            try? await Task.sleep(for: Self.restoringTime)
            isRestoring = false
            settle()
        }
        layout.frames = layout.frames.filter { remaining.contains($0.key) }
        if pendingDay != nil {
            scrollToPendingDay()
        } else if let anchor {
            // The point at this share of the row goes to the same share of the list, which puts the row at `minY`.
            let share = anchor.value.minY / (layout.height - anchor.value.height)
            position.scrollTo(id: anchor.key, anchor: UnitPoint(x: UnitPoint.top.x, y: share))
        }
    }

    private func scrollToPendingDay() {
        guard layout.height > 0, let day = pendingDay,
              let row = rows.last(where: { $0.id.isHeader && $0.item.first <= day }),
              Calendar.current.startOfDay(for: day) <= row.item.last else {
            return
        }
        position.scrollTo(id: row.id, anchor: .top)
        pendingDay = nil
    }

    private func listRows(of item: AgendaItem) -> [AgendaRow] {
        let header = AgendaRow(item: item, entry: nil, id: AgendaRow.Key(day: item.first, entryID: nil, isHeader: true))
        let entries: [TimelineEntry?] = item.entries.isEmpty ? [nil] : item.entries
        return [header] + entries.map { entry in
            AgendaRow(item: item, entry: entry, id: AgendaRow.Key(day: item.first, entryID: entry?.id, isHeader: false))
        }
    }

    /// The day's name in bold and its date beside it; a run of empty days is all name.
    private func title(of item: AgendaItem) -> (name: String, date: String) {
        let calendar = Calendar.current
        guard item.first == item.last else {
            let isThisYear = calendar.isDate(item.last, equalTo: .now, toGranularity: .year)
            let style = Date.FormatStyle.dateTime.weekday().day().month()
            let last = item.last.formatted(isThisYear ? style : style.year())
            return ("\(item.first.formatted(.dateTime.weekday().day())) – \(last)", "")
        }
        let date = item.first.formatted(date: .numeric, time: .omitted)
        if calendar.isDateInToday(item.first) {
            return ("Today", date)
        }
        if calendar.isDateInTomorrow(item.first) {
            return ("Tomorrow", date)
        }
        return (item.first.formatted(.dateTime.weekday(.wide)), date)
    }

    private func texts(of entry: TimelineEntry) -> some View {
        VStack(alignment: .leading, spacing: 1) {
            if let time = timeLine(of: entry) {
                Text(time)
                    .font(.caption.weight(.semibold))
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
            }
            EntryTitle.label(of: entry, lines: typeSize.isAccessibilitySize ? Self.largeTextTitleLines : 1)
                .font(.callout)
            if let location = entry.location, !location.isEmpty {
                Text(location)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
        }
    }

    /// The small line above a title: "all-day", a start time, or a start and an end.
    private func timeLine(of entry: TimelineEntry) -> String? {
        guard let interval = entry.interval else {
            return entry.isAllDay ? "all-day" : nil
        }
        return interval.duration > 0 && entry.kind == .event
            ? (interval.start..<interval.end).formatted(date: .omitted, time: .shortened)
            : interval.start.formatted(date: .omitted, time: .shortened)
    }

    private func button(_ entry: TimelineEntry, on day: Date) -> some View {
        Button {
            tappedDay = day
            model.show(day)
            model.selectedEntryID = entry.id
            // The sidebar row is no place for a popover.
            model.showsPanel = true
            onPick()
        } label: {
            HStack(alignment: .firstTextBaseline) {
                Image(
                    systemName: entry.kind == .event
                        ? "circle.fill"
                        : entry.isCompleted ? "checkmark.circle.fill" : "circle"
                )
                    .font(entry.kind == .reminder ? .callout : .caption2)
                    .foregroundStyle(color(entry))
                    .frame(width: iconWidth)
                    .accessibilityHidden(true)
                texts(of: entry)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(.vertical, Self.rowPadding)
            .frame(minHeight: Self.rowHeight)
            .contentShape(.rect)
            .opacity(entry.isHidden ? Self.hiddenOpacity : 1)
        }
        .buttonStyle(.plain)
    }
}

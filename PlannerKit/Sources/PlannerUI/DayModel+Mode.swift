import Foundation
import PlannerCore
import SwiftUI

extension DayModel {
    /// The set in effect: the Focus one when a Focus filter is active, otherwise the user's choice.
    public var effectiveSet: CalendarSet? {
        sets.first { $0.id == focusSetID ?? activeSetID } ?? sets.first
    }

    /// Every entry of the day on screen, before any filtering.
    public var entries: [TimelineEntry] {
        get { entries(on: day) }
        set { days[Calendar.current.startOfDay(for: day)] = newValue }
    }

    /// Entries the active set and the hidden toggle let through, timed and untimed.
    public var visible: [TimelineEntry] {
        visible(on: day)
    }

    /// The first day the main pane shows: where its scroll settled in this mode, or where the mode puts `day`.
    internal var firstShownDay: Date {
        if let scrollStart, scrollStart.mode == mode {
            return scrollStart.first
        }
        return mode.firstDay(showing: day, calendar: .current)
    }

    /// The start of every day the main pane shows in the current mode.
    public var shownDays: [Date] {
        mode.days(from: firstShownDay, calendar: .current)
    }

    /// What the agenda shows: the loaded days in order, their untimed entries first.
    public var agenda: [AgendaItem] {
        let listed = agendaDays.map { date in
            let shown = visible(on: date)
                .sorted { ($0.interval?.start ?? date) < ($1.interval?.start ?? date) }
            return (day: date, entries: shown)
        }
        return agendaItems(listed, today: .now, calendar: .current)
    }

    /// Every entry of the days on screen, before any filtering.
    public var shownEntries: [TimelineEntry] {
        shownDays.flatMap { entries(on: $0) }
    }

    /// The entry in the inspector, while one of the days on screen or the Reminders view shows it.
    public var selectedEntry: TimelineEntry? {
        guard let selectedEntryID else {
            return nil
        }
        return shownDays.lazy.flatMap { self.visible(on: $0) }.first { $0.id == selectedEntryID }
            ?? (remindersPane.isShown ? reminderRow(selectedEntryID)?.entry : nil)
    }

    /// Writes `value` only when it differs: a write redraws every view that reads the property, changed or not.
    internal func change<Value: Equatable>(_ property: ReferenceWritableKeyPath<DayModel, Value>, to value: Value) {
        if self[keyPath: property] != value {
            self[keyPath: property] = value
        }
    }

    /// Entries of `date` that the active set and the hidden toggle let through.
    public func visible(on date: Date) -> [TimelineEntry] {
        let all = entries(on: date)
        return effectiveSet.map { visibleEntries(all, in: $0, showsHidden: showsHidden) } ?? all
    }

    /// Puts `date` on screen in `mode`.
    public func open(_ date: Date, in mode: ViewMode) {
        self.mode = mode
        show(date)
    }

    /// The main pane's scroll came to rest with `first` as its first day. The day, the title and the sidebar follow,
    /// and the pane stays where it is.
    internal func scrollSettled(at first: Date) {
        show(mode.settledDay(from: first, keeping: day, calendar: .current))
        scrollStart = (mode, first)
    }

    /// The main pane's scroll is passing `first` as its first day: loads the months around what it shows there
    /// and one step further.
    internal func scrollPasses(_ first: Date) {
        let next = mode.scrollStart(at: 1, from: first, calendar: .current)
        agendaShows(first...(mode.days(from: next, calendar: .current).last ?? next))
    }

    /// The dots of `day` in a mini month.
    internal func eventColors(on day: Date) -> [Color] {
        visible(on: day).filter { $0.kind == .event }.map(color)
    }

    internal func color(of entry: TimelineEntry) -> Color {
        // A merged entry takes the colour of its first calendar that the active set shows.
        let shownID = entry.calendarIDs.first { effectiveSet?.calendarIDs.contains($0) ?? true }
        return calendars.first { $0.id == shownID }.map { Color(hex: $0.colorHex) } ?? .secondary
    }
}

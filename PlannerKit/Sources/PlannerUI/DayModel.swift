import CalendarStore
import Foundation
import Observation
import PlannerCore

private let stressCount = 300
/// Also read by `CalendarSetQuery`, which has no model.
internal let savedStateKey = WidgetShare.savedStateKey
/// A plain default, not `SavedState`: the mode suits one device, not all of them.
private let modeKey = "viewMode"

/// State of the planner: the day on screen, the agenda and the month in the sidebar.
/// Sets and hidden events are saved on the device; other edits stay in memory. Only a new event is written to EventKit.
@preconcurrency
@MainActor
@Observable
public final class DayModel {
    /// Where entries come from; `nil` means fixtures.
    internal let store: EventKitStore?
    /// The user's sets and hidden events, as last read or written.
    internal private(set) var saved = SavedState()
    /// Unedited entries of the loaded days, keyed by the start of the day.
    internal var days: [Date: [TimelineEntry]] = [:]
    /// The user's changes, by entry id.
    internal var edits: [String: EntryEdit] = [:]
    /// Entries whose move the calendar has taken, see `forgetSavedMoves()`.
    internal var savedMoves: Set<String> = []
    /// Starts of the months in `days` that are up to date.
    private var loadedMonths: Set<Date> = []
    /// Days read without their call links, see `load(from:)`.
    private var linkless: Set<Date> = []
    /// The days the agenda lists, all loaded.
    internal var agendaDays: [Date] = []
    /// Starts of the first and the last month the agenda should hold.
    private var agendaRange: ClosedRange<Date>
    /// The current day at the last reload, to notice that it changed.
    private var today = Date.now

    /// The invitations the user has not answered, in every calendar; see `DayModel+Invitations`.
    internal var invitations: [PendingInvitation] = []
    /// The Reminders view; see `DayModel+Reminders`.
    internal var remindersPane = RemindersPane()
    /// Calendars and reminder lists, for names and colours.
    public internal(set) var calendars: [CalendarInfo] = []
    /// Calendar sets the user can switch between.
    public internal(set) var sets: [CalendarSet] = []
    /// Says which access is missing and where to allow it, or `nil` when nothing is.
    public internal(set) var accessMessage: String?
    /// Goes up whenever `load()` has to run again.
    public private(set) var reloads = 0
    /// The day on screen, or the one the days on screen are picked around.
    public private(set) var day: Date
    /// The first day on screen where a scroll of the main pane settled in `mode`; `nil` after a jump to a day.
    internal var scrollStart: (mode: ViewMode, first: Date)?
    /// How much time the main pane shows. Remembered across launches.
    public var mode = ViewMode.day {
        didSet {
            guard mode != oldValue else {
                return
            }
            if store != nil {
                UserDefaults.standard.set(mode.rawValue, forKey: modeKey)
            }
            reloads += 1
        }
    }
    /// Any date in the month the sidebar shows; turning to another month loads its days.
    public var month: Date {
        didSet {
            if !Calendar.current.isDate(month, equalTo: oldValue, toGranularity: .month) {
                reloads += 1
            }
        }
    }
    /// The set the user picked.
    public var activeSetID = CalendarSet.everythingID {
        didSet {
            updateSaved { $0.activeSetID = activeSetID }
        }
    }
    /// Set a Focus filter forces, or `nil` when no Focus is active or the user overrode it.
    public var focusSetID: String?
    /// Whether hidden entries are drawn (dimmed).
    public var showsHidden = false
    /// Entry whose details show: in a popover on the entry, or in the panel when `showsPanel` is on.
    public var selectedEntryID: String?
    /// Whether the details are in the sliding panel, which a double click opens, and not in a popover.
    public var showsPanel = false
    /// The draft the editor for a new entry opens with, or `nil` while it is closed. Set it to open the editor.
    public var newEntry: EntryDraft?
    /// Changes to a repeating event that wait for the user to say how much of the series, see `saveOnClose`.
    internal var savingSeries: (draft: EntryDraft, entry: TimelineEntry)?
    /// The entry the user is asked to confirm deleting, see `delete(_:)`.
    public internal(set) var deleting: (entry: TimelineEntry, isRepeating: Bool)?
    /// Debug switch: shows the fixture account with a very busy day instead of the real data.
    public var showsStressDay = false {
        didSet {
            focusSetID = nil
            reload()
        }
    }

    /// Whether the user's own data is on screen. Fixtures are never saved.
    public var showsRealData: Bool {
        store != nil && !showsStressDay
    }

    private var agendaRangeDays: [Date] {
        var result: [Date] = []
        var start = agendaRange.lowerBound
        while start <= agendaRange.upperBound {
            result += daysOfMonth(containing: start, calendar: .current)
            guard let next = Calendar.current.dateInterval(of: .month, for: start)?.end else {
                break
            }
            start = next
        }
        return result
    }

    /// Creates a model filled with fixture data for `day`.
    public init(day: Date = .now) {
        self.day = day
        month = day
        agendaRange = agendaMonths(day...day, showing: day...day, calendar: .current)
        store = nil
        loadFixtures()
    }

    /// Creates a model that shows today from `store`, once `load()` has run.
    public init(store: EventKitStore) {
        let now = Date.now
        day = now
        month = now
        agendaRange = agendaMonths(now...now, showing: now...now, calendar: .current)
        self.store = store
        saved = .read(key: savedStateKey)
        activeSetID = saved.activeSetID
        mode = UserDefaults.standard.string(forKey: modeKey).flatMap(ViewMode.init) ?? .day
    }

    /// Puts another day on screen. Does nothing when `newDay` is already shown.
    public func show(_ newDay: Date) {
        scrollStart = nil
        guard !Calendar.current.isDate(newDay, inSameDayAs: day) else {
            return
        }
        day = newDay
        month = newDay
        agendaRange = agendaMonths(agendaRange, showing: newDay...newDay, calendar: .current)
        selectedEntryID = nil
        if store == nil {
            // Fixture entries have the same ids every day.
            edits = [:]
        }
        reloads += 1
    }

    /// Tells which days of the agenda are on screen, so that the months around them get loaded.
    public func agendaShows(_ visible: ClosedRange<Date>) {
        let range = agendaMonths(agendaRange, showing: visible, calendar: .current)
        if range != agendaRange {
            agendaRange = range
            reloads += 1
        }
    }

    /// Asks for a fresh `load()` of everything.
    /// When the date has changed and the old today was on screen, moves on to the new one.
    public func reload() {
        let wasToday = Calendar.current.isDate(day, inSameDayAs: today)
        today = .now
        if wasToday {
            show(today)
        }
        loadedMonths = []
        reloads += 1
    }

    /// Reads the months that are missing for the timeline, the agenda and the mini month.
    /// Asks for calendar and reminder access when it is missing.
    public func load() async {
        guard let store, !showsStressDay else {
            loadFixtures()
            return
        }
        await load(from: store)
        if accessMessage != nil, !Task.isCancelled {
            await store.requestAccess()
            loadedMonths = []
            await load(from: store)
        }
        await loadInvitations(from: store)
    }

    /// Moves a timed entry, or gives an untimed one a time, keeping its duration (`defaultDuration` if it had none).
    /// The move shows at once and is then saved to the calendar, see `saveMove`.
    public func move(_ entryID: String, toStart start: Date, defaultDuration: TimeInterval) {
        edit(entryID) { edit, entry in
            // An all-day event that gets a time is as long as a reminder that had none.
            let length = entry.isAllDay ? nil : entry.interval?.duration
            let interval = DateInterval(start: start, duration: length ?? defaultDuration)
            edit.interval = interval
            Task { await saveMove(of: entry, to: interval) }
        }
    }

    /// Hides or unhides an entry. An event stays hidden after a relaunch, a reminder does not.
    public func setHidden(_ isHidden: Bool, for entryID: String) {
        edit(entryID) { edit, entry in
            edit.isHidden = isHidden
            updateSaved { $0.setHidden(isHidden, for: entry) }
        }
    }

    /// Saves a set the user edited, or adds and picks a new one.
    public func save(_ set: CalendarSet) {
        let isNew = !sets.contains { $0.id == set.id }
        updateSaved { $0.save(set) }
        if isNew {
            activeSetID = set.id
        }
    }

    internal func updateSaved(_ change: (inout SavedState) -> Void) {
        guard showsRealData else {
            return
        }
        // Another window may have saved since this one last read.
        saved = .read(key: savedStateKey)
        change(&saved)
        sets = saved.allSets(calendars: calendars)
        do {
            UserDefaults.standard.set(try JSONEncoder().encode(saved), forKey: savedStateKey)
            // Only when they changed: every write of this key goes to iCloud.
            if SyncedMarks(data: UserDefaults.standard.data(forKey: SyncedMarks.defaultsKey)) != saved.synced {
                UserDefaults.standard.set(saved.synced.encoded(), forKey: SyncedMarks.defaultsKey)
            }
        } catch {
            assertionFailure("Saved state does not encode: \(error)")
        }
    }

    private func edit(_ entryID: String, _ change: (inout EntryEdit, TimelineEntry) -> Void) {
        guard let entry = shownEntries.first(where: { $0.id == entryID }) else {
            return
        }
        change(&edits[entryID, default: EntryEdit(of: entry)], entry)
    }

    internal func entries(on date: Date) -> [TimelineEntry] {
        guard let interval = Calendar.current.dateInterval(of: .day, for: date) else {
            return []
        }
        return editedEntries((days[interval.start] ?? []) + movedIn(to: interval), edits: edits, on: interval)
    }

    private func load(from store: EventKitStore) async {
        let started = reloads
        let newAgendaDays = agendaRangeDays
        let needed = months(for: newAgendaDays)
        let kept = loadedMonths
        let missing = await store.missingAccess
        let newCalendars = await store.calendars
        // First pass, the days on screen: reading every month around them takes seconds on a full account.
        // A month or a year comes in portions, from the day in focus outwards, each shown as it arrives.
        let onScreen = shownDays.compactMap { Calendar.current.dateInterval(of: .day, for: $0)?.start }
        // The month and the year show no Join button, and finding the link is most of the time a read takes.
        // A day read without is read again once a mode that shows the button needs it.
        let findsLinks = mode != .month && mode != .year
        let isStale = { [linkless] (dates: [Date]) in findsLinks && dates.contains(where: linkless.contains) }
        var fresh: Set<Date> = []
        for chunk in loadingChunks(onScreen, mode: mode, around: day, calendar: .current)
        where kept.isEmpty || !chunk.allSatisfy({ days[$0] != nil }) || isStale(chunk) {
            let first = await store.entries(on: chunk, includesCompleted: showsCompleted, findsCallLinks: findsLinks)
            guard started == reloads else {
                return
            }
            show(newCalendars)
            days.merge(first.mapValues(saved.marking)) { _, new in new }
            linkless = findsLinks ? linkless.subtracting(chunk) : linkless.union(chunk)
            fresh.formUnion(chunk)
            forgetSaved()
            if agendaDays.isEmpty {
                agendaDays = newAgendaDays.filter { days[$0] != nil }
            }
        }
        // Month by month: the store goes through every event it read for each day.
        var newDays: [Date: [TimelineEntry]] = [:]
        for (start, dates) in needed
        where (!kept.contains(start) || isStale(dates)) && !dates.allSatisfy(fresh.contains) {
            let read = await store.entries(on: dates, includesCompleted: showsCompleted, findsCallLinks: findsLinks)
            newDays.merge(read) { _, new in new }
        }
        // Something changed meanwhile, and another load follows.
        guard started == reloads else {
            return
        }
        // Through `change`: a write redraws the views that read the value, changed or not.
        change(\.accessMessage, to: accessText(missing: missing))
        show(newCalendars)
        // Months read before stay, so going back to a month or a year shows it at once; `reload()` marks all of
        // them stale, and a stale one is shown as it was and read again when it is next needed.
        // shortcut: nothing is ever dropped, bound it if a session that pages through many years grows too large.
        change(\.days, to: days.merging(newDays.mapValues(saved.marking)) { _, new in new })
        linkless = findsLinks ? linkless.subtracting(newDays.keys) : linkless.union(newDays.keys)
        loadedMonths = kept.union(needed.keys)
        change(\.agendaDays, to: newAgendaDays)
        forgetSaved()
    }

    private func show(_ newCalendars: [CalendarInfo]) {
        change(\.calendars, to: newCalendars)
        saved = .read(key: savedStateKey)
        change(\.sets, to: saved.allSets(calendars: newCalendars))
    }

    /// The days to load, by month: those of `agenda`, of the days on screen and of the mini month.
    private func months(for agenda: [Date]) -> [Date: [Date]] {
        func monthStart(_ date: Date) -> Date {
            Calendar.current.dateInterval(of: .month, for: date)?.start ?? date
        }
        let shown = Set((shownDays + [month]).map(monthStart))
            .flatMap { daysOfMonth(containing: $0, calendar: .current) }
        return Dictionary(grouping: Set(agenda + shown).sorted(), by: monthStart)
    }

    private func loadFixtures() {
        accessMessage = nil
        calendars = Fixtures.calendars
        sets = Fixtures.sets
        agendaDays = agendaRangeDays
        invitations = fixtureInvitations
        days = Dictionary(uniqueKeysWithValues: months(for: agendaDays).values.joined().map { date in
            (date, Fixtures.entries(on: date))
        })
        if showsStressDay {
            entries = Fixtures.stressEntries(on: day, count: stressCount)
        }
    }

    deinit {
        // Nothing to release; SwiftLint's required_deinit wants it stated.
    }
}

/// What to tell the user when access to `missing` kinds of data was not given; `nil` when nothing is missing.
private func accessText(missing: [String]) -> String? {
    missing.isEmpty
        ? nil
        : "Planner cannot read your \(missing.joined(separator: " and ")). "
            + "Allow full access in Settings, under Privacy & Security."
}

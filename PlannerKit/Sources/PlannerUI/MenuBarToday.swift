#if os(macOS)
import Foundation
import Observation
import PlannerCore

/// What the menu bar item needs to know: whether the app is in the Dock, and today, read by itself, since the
/// model holds the days a window looks at and there may be no window. `BackgroundRefresh` keeps today current.
@preconcurrency
@MainActor
@Observable
internal final class MenuBarToday {
    internal static let shared = MenuBarToday()

    /// Whether the app is in the Dock; without it only the menu bar item is left. `PlannerAppDelegate` sets it.
    internal var hasDockIcon = true

    /// The entries of today as read, before the set and the hidden events are applied.
    private var entries: [TimelineEntry] = []
    /// The calendars as last read here: the model's are read only when a window loads.
    private var calendars: [CalendarInfo] = []
    /// The moment the menu shows; moves on every minute.
    private var now = Date.now

    private init() {
        // One for the app.
    }

    /// What the menu bar item shows, in the calendar set `model` has picked.
    internal func day(of model: DayModel) -> MenuBarDay {
        MenuBarDay(WidgetShare.visible(entries, calendars: calendars, state: model.saved), at: now)
    }

    /// Reads today again. Fixtures stay out of the menu bar.
    internal func read(for model: DayModel) async {
        guard let store = model.store, model.showsRealData else {
            return
        }
        let today = Date.now
        calendars = await store.calendars
        entries = await store.entries(on: [today])[today] ?? []
        // Not `today`: a minute may have ticked during the read, and the older time would bring back what is over.
        now = .now
    }

    /// A minute has passed: what is over leaves the list.
    internal func tick() {
        now = .now
    }

    deinit {
        // Nothing to release; SwiftLint's required_deinit wants it stated.
    }
}
#endif

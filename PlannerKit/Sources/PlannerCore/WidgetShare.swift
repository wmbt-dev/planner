import Foundation

/// The app-side state the widgets need, kept where both the app and its widget extension can read it.
///
/// That place is the defaults of an App Group. Until the owner adds the group to both targets, each of them gets
/// defaults of its own under that name: the app's copy goes nowhere, and the widgets read a first-launch state,
/// which shows every calendar and hides nothing.
public enum WidgetShare {
    /// Today's forecast as the app last had it, worded by the app so the widgets need no weather service.
    public struct Weather: Codable, Sendable, Hashable {
        /// Any moment of the day the forecast is for.
        public let date: Date
        /// The SF Symbol of the day's condition.
        public let symbolName: String
        /// The condition and the temperatures, for VoiceOver.
        public let spoken: String
        /// The high in bare degrees, such as "5°".
        public let high: String
        /// The low in bare degrees.
        public let low: String

        /// The widget's copy of `forecast`.
        public init(_ forecast: DayForecast) {
            let degrees = forecast.temperatures()
            date = forecast.date
            symbolName = forecast.symbolName
            spoken = forecast.spoken()
            // "4°C" takes too much of a small widget.
            high = degrees.high.filter { !$0.isLetter }
            low = degrees.low.filter { !$0.isLetter }
        }
    }

    /// Whether this is Planner Dev (docs/testflight.md) or its widgets, and not Planner.
    internal static let isDev = Bundle.main.bundleIdentifier?.contains(".dev") == true
    /// The App Group both targets have to be in. Planner Dev has a group of its own.
    public static let groupID = isDev ? "group.me.wmbt.Planner.dev" : "group.me.wmbt.Planner"
    /// The key of the saved state, in the app's own defaults and in the group's.
    public static let savedStateKey = "savedState"

    private static let weatherKey = "widgetWeather"
    private static let wombatKey = "widgetWombat"
    private static let tickedKey = "widgetTicked"

    private static var defaults: UserDefaults {
        UserDefaults(suiteName: groupID) ?? .standard
    }

    /// Copies the app's saved state to the group, for the widgets.
    public static func publish() {
        let own = UserDefaults.standard
        if let data = own.data(forKey: savedStateKey) {
            defaults.set(data, forKey: savedStateKey)
        }
        defaults.set(own.string(forKey: WombatStyle.defaultsKey), forKey: wombatKey)
    }

    /// The style of the wombat a widget with nothing left shows.
    public static func wombatStyle() -> WombatStyle {
        defaults.string(forKey: wombatKey).flatMap(WombatStyle.init) ?? .pixel
    }

    /// Hands the widgets today's forecast, or takes it away when there is none.
    public static func publish(weather forecast: DayForecast?) {
        defaults.set(forecast.flatMap { try? JSONEncoder().encode(Weather($0)) }, forKey: weatherKey)
    }

    /// The forecast the app last published, if it is for the day of `now`.
    public static func weather(on now: Date, calendar: Calendar) -> Weather? {
        defaults.data(forKey: weatherKey)
            .flatMap { try? JSONDecoder().decode(Weather.self, from: $0) }
            .flatMap { calendar.isDate($0.date, inSameDayAs: now) ? $0 : nil }
    }

    /// Notes that a widget ticked the reminder `reminderID` at `now`, for `ticked(at:)`.
    public static func tick(_ reminderID: String, at now: Date) {
        var ticked = ticked(at: now)
        ticked[reminderID] = now
        defaults.set(ticked, forKey: tickedKey)
    }

    /// The reminders a widget ticked a moment before `now` and still shows, by id with the moment of the tick:
    /// see `JustCompleted`.
    public static func ticked(at now: Date) -> [String: Date] {
        JustCompleted.shown(defaults.dictionary(forKey: tickedKey)?.compactMapValues { $0 as? Date } ?? [:], at: now)
    }

    /// The state the app last published, or a first-launch one.
    public static func savedState() -> SavedState {
        // Not `SavedState.read`: that keeps a copy of unreadable data, and a widget only reads.
        defaults.data(forKey: savedStateKey).flatMap { try? JSONDecoder().decode(SavedState.self, from: $0) }
            ?? SavedState()
    }

    /// Of `entries`, those a widget shows under `state`: in the picked set, not hidden and of no part in
    /// `hiding`. A picked set that is gone counts as "Everything".
    public static func visible(
        _ entries: [TimelineEntry],
        calendars: [CalendarInfo],
        state: SavedState,
        hiding: Set<WidgetPart> = []
    ) -> [TimelineEntry] {
        let sets = state.allSets(calendars: calendars)
        guard let set = sets.first(where: { $0.id == state.activeSetID }) ?? sets.first else {
            return []
        }
        return visibleEntries(state.markingHidden(entries), in: set, showsHidden: false)
            .filter { !hiding.contains(.of($0)) }
    }
}

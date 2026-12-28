import AppIntents
import PlannerCore

/// Finds the calendar sets the app has saved, "Everything" first.
public struct CalendarSetQuery: EntityQuery {
    // Read from the defaults, not from a model: the system may ask while the app has no window.
    private var all: [CalendarSetEntity] {
        SavedState.read(key: savedStateKey).allSets(calendars: []).map(CalendarSetEntity.init)
    }

    /// Creates the query.
    public init() {
        // Nothing to set up.
    }

    /// The sets with `identifiers`; one that was deleted is left out.
    public func entities(for identifiers: [String]) -> [CalendarSetEntity] {
        all.filter { identifiers.contains($0.id) }
    }

    /// Every set, for the picker in system Settings.
    public func suggestedEntities() -> [CalendarSetEntity] {
        all
    }
}

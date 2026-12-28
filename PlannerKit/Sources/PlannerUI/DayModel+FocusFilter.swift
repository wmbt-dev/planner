import PlannerCore

/// The set the system's Focus filter named when it was last read. One for the app, as the Focus is.
@MainActor private var lastFocusFilter: String?

extension DayModel {
    /// Deletes one of the user's sets.
    public func deleteSet(_ setID: String) {
        updateSaved { $0.deleteSet(setID) }
        if activeSetID == setID {
            activeSetID = CalendarSet.everythingID
        }
        // A Focus whose set is gone forces nothing.
        if focusSetID == setID {
            focusSetID = nil
        }
    }

    /// Takes the set the system's Focus filter names now, `nil` when no Focus with a filter is on.
    /// Only `focusSetID` changes, so the set picked by hand comes back when the Focus ends, and the set's
    /// own calendar and list for new entries follow as for any set in effect.
    internal func applyFocusFilter(_ setID: String?) {
        // The sets of a model on the system calendars are empty until its first load.
        let known = showsRealData ? saved.allSets(calendars: calendars) : sets
        let forced = PlannerCore.focusSetID(filter: setID, last: lastFocusFilter, forced: focusSetID, sets: known)
        lastFocusFilter = setID
        if forced != focusSetID {
            focusSetID = forced
        }
    }
}

import Foundation

/// The entry to change is no longer in the calendar, for one deleted on another device meanwhile.
internal struct MissingEntry: LocalizedError {
    internal var errorDescription: String? {
        "This entry is no longer in the calendar."
    }
}

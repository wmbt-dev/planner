import Foundation

/// The set a Focus forces once the system has reported `filter`, the set its Focus filter names;
/// `nil` when no Focus with a filter is on.
/// - Parameters:
///   - filter: The set the system reports now.
///   - last: The set it reported the time before.
///   - forced: The set forced until now, `nil` when none is or the user picked another by hand.
///   - sets: The sets that exist.
/// - Returns: `forced` when the report repeats `last`, so that a pick by hand lasts until the Focus changes;
///   otherwise `filter`, or `nil` when its set is gone, which leaves the user's own pick in effect.
public func focusSetID(filter: String?, last: String?, forced: String?, sets: [CalendarSet]) -> String? {
    guard filter != last else {
        return forced
    }
    return sets.contains { $0.id == filter } ? filter : nil
}

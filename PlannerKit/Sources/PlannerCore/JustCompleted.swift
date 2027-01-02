import Foundation

/// A reminder ticked where the completed ones do not show stays in its place, ticked, for a moment and then
/// leaves: the Reminders view with Show Completed off, and the widget.
public enum JustCompleted {
    /// How long it stays, in seconds.
    public static let delay = 1.0

    /// Whether a reminder ticked at `ticked` still shows at `now`; one that was not ticked here does not.
    public static func shows(tickedAt ticked: Date?, at now: Date) -> Bool {
        // Either way round: a clock set back must not keep it for good.
        ticked.map { abs(now.timeIntervalSince($0)) < delay } ?? false
    }

    /// Of `ticked`, the reminders by id with the moment each was ticked, those that still show at `now`.
    public static func shown(_ ticked: [String: Date], at now: Date) -> [String: Date] {
        ticked.filter { shows(tickedAt: $0.value, at: now) }
    }
}

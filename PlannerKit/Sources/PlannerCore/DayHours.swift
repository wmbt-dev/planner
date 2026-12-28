import Foundation

/// The hours the user's day runs from and to, and where the hour grid opens because of them.
public enum DayHours {
    /// The user defaults key of the hour the day starts at.
    public static let startKey = "dayStartHour"
    /// The user defaults key of the hour the day ends at.
    public static let endKey = "dayEndHour"
    /// The hour a day starts at until the user says otherwise.
    public static let defaultStart = 8
    /// The hour a day ends at until the user says otherwise.
    public static let defaultEnd = 20
    /// The hours of a day.
    public static let dayLength = 24

    /// The hour at the top of the grid when it opens with `visible` hours on screen.
    ///
    /// A day other than today opens at `start`, or at `firstEntry` when that is earlier. Today (`now` is its hour,
    /// with the minutes as a fraction) opens with now in the middle, but shows nothing before the start of the
    /// day or after its `end` while now is between the two.
    public static func openingHour(
        now: Double?,
        firstEntry: Double?,
        start: Int,
        end: Int,
        visible: Double
    ) -> Double {
        let half = 0.5
        let first = min(Double(start), firstEntry ?? Double(start))
        let last = max(Double(end), first)
        var top = first
        if let now {
            top = now - visible * half
            if now >= first, now <= last {
                // The start of the day wins where both do not fit.
                top = max(min(top, last - visible), first)
            }
        }
        return min(max(top, 0), max(Double(dayLength) - visible, 0))
    }
}

import Foundation

extension DayModel {
    internal static let showsCompletedKey = "showsCompletedReminders"

    /// Whether reminders that are ticked in Reminders show, struck through, on their due day.
    /// Remembered across launches; a plain default and not a stored property, changing it reloads the days.
    public var showsCompleted: Bool {
        get {
            UserDefaults.standard.bool(forKey: Self.showsCompletedKey)
        }
        set {
            UserDefaults.standard.set(newValue, forKey: Self.showsCompletedKey)
            if !newValue {
                // Off the screen at once; the reload that follows reads the days again in the background.
                days = days.mapValues { $0.filter { !$0.isCompleted } }
            }
            reload()
        }
    }

    /// Asks the accounts for what is new, then reads everything again. The system syncs by itself too; this is
    /// for when the user does not want to wait for it.
    public func refresh() {
        Task {
            await store?.refreshSources()
            reload()
        }
    }
}

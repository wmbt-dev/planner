import Foundation

/// How the wombat on an empty screen feels; one drawing per mood.
public enum WombatMood: String, Sendable, CaseIterable {
    case allDone = "Happy"
    case noResults = "Puzzled"
    case nothingPlanned = "Calm"

    /// The mood for a day whose rail has no rows: calm when the day has nothing at all, happy when all it has
    /// are completed reminders, and `nil` when something else is still on the day, such as an all-day event.
    public static func forDay(_ entries: [TimelineEntry]) -> Self? {
        if entries.isEmpty {
            return .nothingPlanned
        }
        return entries.allSatisfy { $0.kind == .reminder && $0.isCompleted } ? .allDone : nil
    }

    /// The name of the drawing in the app's asset catalog.
    public func imageName(in style: WombatStyle) -> String {
        "Wombat" + style.rawValue + rawValue
    }
}

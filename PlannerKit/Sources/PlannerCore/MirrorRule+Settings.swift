import Foundation

extension MirrorRule {
    private static let missingName = "Missing calendar"

    /// Whether the rule can be saved, switched on and shown to the engine: it has a name, at least one source,
    /// a target among `calendars` that accepts events and is not a source, a title for its copies, and a window.
    public func isComplete(calendars: [CalendarInfo]) -> Bool {
        guard let target = calendars.first(where: { $0.id == targetCalendarID }) else {
            return false
        }
        let hasTitle = fields.contains(.title) || !placeholderTitle.trimmingCharacters(in: .whitespaces).isEmpty
        return !name.trimmingCharacters(in: .whitespaces).isEmpty
            && !sourceCalendarIDs.isEmpty
            && !sourceCalendarIDs.contains(targetCalendarID)
            && target.allowsModifications
            && !target.isReminderList
            && hasTitle
            && daysBack >= 0
            && daysAhead >= 0
    }

    /// The sources and the target by name, such as "Personal, Family → Work"; a calendar that is gone says so.
    public func summary(calendars: [CalendarInfo]) -> String {
        func name(_ calendarID: String) -> String {
            calendars.first { $0.id == calendarID }?.name ?? Self.missingName
        }
        let sources = sourceCalendarIDs.isEmpty ? "No calendars" : sourceCalendarIDs.map(name).joined(separator: ", ")
        return "\(sources) → \(targetCalendarID.isEmpty ? "No calendar" : name(targetCalendarID))"
    }
}

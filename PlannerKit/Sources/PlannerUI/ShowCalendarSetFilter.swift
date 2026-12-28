import AppIntents
import Foundation

/// The Focus filter: in system Settings a Focus gets one calendar set, and the app shows it while that Focus is on.
public struct ShowCalendarSetFilter: SetFocusFilterIntent {
    public static let title: LocalizedStringResource = "Show Calendar Set"
    public static let description: IntentDescription? = "Shows one calendar set while this Focus is on."
    /// Posted by `perform()` with the id of the set as the object, or none when the Focus ended.
    internal static let performed = Notification.Name("ShowCalendarSetFilter.performed")

    /// The set to show; `nil` when no Focus with this filter is on.
    @Parameter(title: "Calendar Set")
    public var calendarSet: CalendarSetEntity?

    public var displayRepresentation: DisplayRepresentation {
        DisplayRepresentation(title: "Show Calendar Set", subtitle: "\(calendarSet?.name ?? "No set chosen")")
    }

    /// Creates the filter with no set.
    public init() {
        // The system fills in the parameter.
    }

    /// Tells the open windows; with none open, the next one reads `current`, see `FocusFilterSync`.
    public func perform() -> some IntentResult {
        NotificationCenter.default.post(name: Self.performed, object: calendarSet?.id)
        return .result()
    }
}

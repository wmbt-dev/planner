import AppIntents
import CalendarStore
import PlannerCore
import WidgetKit

/// Ticks a reminder from its circle in the widget, without opening the app: the one thing a widget writes.
public struct CompleteReminder: AppIntent {
    public static let title: LocalizedStringResource = "Complete Reminder"
    /// Only the widget's button runs it: it names the reminder by an id nobody could type into Shortcuts.
    public static let isDiscoverable = false

    /// The id of the reminder's entry in the widget.
    @Parameter(title: "Reminder")
    public var entryID: String

    /// Creates the intent; the system does.
    public init() {
        // The button sets the reminder.
    }

    internal init(entryID: String) {
        self.entryID = entryID
    }

    /// Ticks the reminder in Reminders and has the widgets read the day again, in which it shows ticked for a
    /// moment more. Throws when it is gone.
    public func perform() async throws -> some IntentResult {
        let reminderID = ReminderItem.id(ofEntryID: entryID)
        try await EventKitStore().setCompleted(true, reminderID: reminderID)
        WidgetShare.tick(reminderID, at: .now)
        WidgetCenter.shared.reloadAllTimelines()
        return .result()
    }
}

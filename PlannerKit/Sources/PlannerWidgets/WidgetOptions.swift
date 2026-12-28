import AppIntents
import PlannerCore
import WidgetKit

/// What one widget shows, set for that widget with "Edit Widget". Everything shows until it is turned off.
public struct WidgetOptions: WidgetConfigurationIntent {
    public static let title: LocalizedStringResource = "Today"
    public static let description = IntentDescription("Choose what this widget shows.")

    /// Events with a time.
    @Parameter(title: "Events", default: true)
    public var showsEvents: Bool

    /// Reminders with a time.
    @Parameter(title: "Reminders", default: true)
    public var showsReminders: Bool

    /// Events that last all day.
    @Parameter(title: "All-Day Events", default: true)
    public var showsAllDayEvents: Bool

    /// Reminders without a time.
    @Parameter(title: "All-Day Reminders", default: true)
    public var showsAllDayReminders: Bool

    /// Today's forecast.
    @Parameter(title: "Weather", default: true)
    public var showsWeather: Bool

    /// The wombat of a day with nothing left.
    @Parameter(title: "Wombat", default: true)
    public var showsWombat: Bool

    /// The parts turned off.
    internal var hidden: Set<WidgetPart> {
        let shown: [(WidgetPart, Bool)] = [
            (.events, showsEvents),
            (.reminders, showsReminders),
            (.allDayEvents, showsAllDayEvents),
            (.allDayReminders, showsAllDayReminders),
            (.weather, showsWeather),
            (.wombat, showsWombat),
        ]
        return Set(shown.filter { !$0.1 }.map(\.0))
    }

    /// Creates the options; the system does.
    public init() {
        // Each switch starts at its default.
    }
}

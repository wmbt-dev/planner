import PlannerCore
import SwiftUI
import WidgetKit

/// Today in the planner: the next entries on the Home Screen, the next event and what is left on the Lock Screen.
public struct PlannerWidget: Widget {
    // The Lock Screen shapes do not exist on the Mac.
    #if os(iOS)
    private static let families: [WidgetFamily] = [
        .systemSmall, .systemMedium, .systemLarge, .accessoryRectangular, .accessoryCircular, .accessoryInline,
    ]
    #else
    private static let families: [WidgetFamily] = [.systemSmall, .systemMedium, .systemLarge]
    #endif

    public var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: "Today", intent: WidgetOptions.self, provider: DayProvider()) { snapshot in
            WidgetDayView(snapshot: snapshot)
                .containerBackground(.background, for: .widget)
                // A widget has no buttons: a tap anywhere opens the app on the day.
                .widgetURL(DayLink.url(for: snapshot.date, calendar: .current))
        }
        .configurationDisplayName("Today")
        .description("The next events and reminders of today.")
        .supportedFamilies(Self.families)
    }

    /// Creates the widget; the system does.
    public init() {
        // Nothing to set up.
    }
}

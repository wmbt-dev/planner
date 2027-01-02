import CalendarStore
import Foundation
import PlannerCore
import WidgetKit

/// Reads today for the widget. It only ever reads: the one thing a widget writes is `CompleteReminder`.
internal struct DayProvider: AppIntentTimelineProvider {
    /// The simulator has no accounts, so there the widget shows the fixture day.
    #if targetEnvironment(simulator)
    private static let usesFixtures = true
    #else
    private static let usesFixtures = false
    #endif
    /// The fixture day is shown as of 09:10, when most of it is still ahead.
    private static let fixtureHour = 9
    private static let fixtureMinute = 10
    /// How long a timeline lasts at most, in seconds: changes made on another device show within the hour.
    private static let refreshInterval = 3_600.0

    private static func size(_ family: WidgetFamily) -> WidgetSize {
        switch family {
        case .systemSmall:
            .small

        case .systemMedium:
            .medium

        #if os(iOS)
        case .accessoryRectangular:
            .lockRectangular

        case .accessoryCircular, .accessoryInline:
            .lockCount
        #endif

        default:
            .large
        }
    }

    private static func fixture(_ family: WidgetFamily) -> DaySnapshot {
        let calendar = Calendar.current
        let now = calendar.date(bySettingHour: fixtureHour, minute: fixtureMinute, second: 0, of: .now) ?? .now
        return DaySnapshot(
            date: now,
            day: WidgetDay(Fixtures.entries(on: now, calendar: calendar), at: now, size: size(family)),
            colors: colors(of: Fixtures.calendars)
        )
    }

    private static func colors(of calendars: [CalendarInfo]) -> [String: UInt32] {
        Dictionary(calendars.map { ($0.id, $0.colorHex) }) { first, _ in first }
    }

    /// Today from now until the next refresh: one snapshot now and one for each moment an event ends.
    private static func timeline(
        _ family: WidgetFamily,
        hiding hidden: Set<WidgetPart>
    ) async -> Timeline<DaySnapshot> {
        let now = Date.now
        let calendar = Calendar.current
        let tomorrow = calendar.dateInterval(of: .day, for: now)?.end ?? now.addingTimeInterval(refreshInterval)
        let refresh = min(tomorrow, now.addingTimeInterval(refreshInterval))
        let store = EventKitStore()
        guard await !store.missingAccess.contains("calendars") else {
            let day = WidgetDay([], at: now, size: size(family))
            let message = "Open Planner to allow access to your calendars."
            return Timeline(
                entries: [DaySnapshot(date: now, day: day, colors: [:], message: message)],
                policy: .after(refresh)
            )
        }
        let calendars = await store.calendars
        // A reminder the widget ticked a moment ago is read too: it shows ticked, then an entry drops it.
        let ticked = WidgetShare.ticked(at: now)
        let read = await store.entries(
            on: [now],
            calendar: calendar,
            includesCompleted: !ticked.isEmpty,
            findsCallLinks: false
        )[now] ?? []
        // Added before the widget's own rules, which hold for a ticked reminder as for any other.
        let entries = WidgetShare.visible(
            widgetEntries(read, ticked: await tickedReminders(ticked, in: store), calendar: calendar),
            calendars: calendars,
            state: WidgetShare.savedState(),
            hiding: hidden
        )
        let moments = [now] + widgetReloads(entries, after: now, before: refresh, ticked: ticked)
        let weather = hidden.contains(.weather) ? nil : WidgetShare.weather(on: now, calendar: calendar)
        let wombat = hidden.contains(.wombat) ? nil : WidgetShare.wombatStyle()
        return Timeline(
            entries: moments.map { moment in
                DaySnapshot(
                    date: moment,
                    day: WidgetDay(entries, at: moment, size: size(family), ticked: ticked),
                    colors: colors(of: calendars),
                    weather: weather,
                    wombat: wombat
                )
            },
            policy: .after(refresh)
        )
    }

    /// The reminders the widget ticked a moment ago, as Reminders has them now. Read one by one: a ticked one
    /// that was overdue is not among the completed ones of today.
    private static func tickedReminders(_ ticked: [String: Date], in store: EventKitStore) async -> [ReminderItem] {
        var items: [ReminderItem] = []
        for reminderID in ticked.keys.sorted() {
            if let item = await store.reminder(withID: reminderID) {
                items.append(item)
            }
        }
        return items
    }

    internal func placeholder(in context: Context) -> DaySnapshot {
        Self.fixture(context.family)
    }

    internal func snapshot(for configuration: WidgetOptions, in context: Context) async -> DaySnapshot {
        let family = context.family
        // The widget gallery shows the fixture day, not the user's.
        guard !context.isPreview, !Self.usesFixtures else {
            return Self.fixture(family)
        }
        return await Self.timeline(family, hiding: configuration.hidden).entries.first ?? Self.fixture(family)
    }

    internal func timeline(for configuration: WidgetOptions, in context: Context) async -> Timeline<DaySnapshot> {
        guard !Self.usesFixtures else {
            return Timeline(entries: [Self.fixture(context.family)], policy: .never)
        }
        return await Self.timeline(context.family, hiding: configuration.hidden)
    }
}

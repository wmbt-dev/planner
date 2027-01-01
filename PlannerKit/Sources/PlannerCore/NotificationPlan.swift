import Foundation

/// Decides which notifications Planner schedules. The system delivers them; nothing here talks to it.
public enum NotificationPlan {
    /// The master switch in the defaults; off until the user turns it on, since Calendar and Reminders notify too.
    public static let enabledKey = "notificationsEnabled"
    /// Seconds before the start at which an event without alerts of its own is notified, in the defaults.
    public static let leadKey = "notificationLead"
    /// Fifteen minutes before, until the user picks another.
    public static let defaultLead = EntryAlert.Offset.fifteenMinutes.rawValue
    /// iOS keeps the 64 pending notifications of an app that fire soonest and drops the rest.
    public static let pendingLimit = 64
    /// How many days ahead are read: as many as fill the limit at one notification a day. A busier calendar
    /// cannot use a day more, and a quieter one is planned two months ahead of the last refresh.
    public static let horizonDays = pendingLimit

    /// The notifications still to come after `now`, the nearest first, at most `limit`.
    ///
    /// An event is notified at each of its alerts, or `lead` seconds before it starts when it has none; an all-day
    /// event only at alerts of its own. Copies of one event in several calendars notify once. A reminder is
    /// notified when it is due, if it is due at a time. Muted and hidden entries are left out.
    public static func make(
        from sources: NotificationSources,
        state: SavedState,
        lead: TimeInterval,
        now: Date,
        calendar: Calendar = .current,
        limit: Int = pendingLimit
    ) -> [PlannedNotification] {
        var indexByKey: [DuplicateKey: Int] = [:]
        var events: [(event: EventSnapshot, alerts: [EntryAlert])] = []
        for event in sortedByStart(sources.events)
        where !state.mutes.covers(event, calendar: calendar) && !state.hides(HideKey(event, calendar: calendar)) {
            let alerts = sources.alerts[event.id] ?? []
            if let index = indexByKey[DuplicateKey(event, calendar: calendar)] {
                events[index].alerts += alerts
            } else {
                indexByKey[DuplicateKey(event, calendar: calendar)] = events.count
                events.append((event, alerts))
            }
        }
        let fromEvents = events.flatMap { event, alerts in
            let used = alerts.isEmpty && !event.isAllDay ? [.before(lead)] : alerts
            return Set(used.map { fire(of: $0, start: event.start) }).map { fire in
                PlannedNotification(
                    entryID: event.id,
                    title: event.title,
                    fire: fire,
                    start: event.start,
                    calendar: calendar,
                    isAllDay: event.isAllDay
                )
            }
        }
        let fromReminders = sources.reminders.compactMap { reminder -> PlannedNotification? in
            guard !reminder.isCompleted, reminder.due.hour != nil, !state.mutes.covers(reminder),
                  let due = dueDate(of: reminder.due, calendar: calendar) else {
                return nil
            }
            return PlannedNotification(
                entryID: reminder.id,
                title: reminder.title,
                fire: due,
                start: due,
                calendar: calendar
            )
        }
        let upcoming = (fromEvents + fromReminders)
            .filter { $0.fire > now }
            .sorted { ($0.fire, $0.title, $0.id) < ($1.fire, $1.title, $1.id) }
        return Array(upcoming.prefix(limit))
    }

    private static func fire(of alert: EntryAlert, start: Date) -> Date {
        switch alert {
        case .before(let seconds):
            start - seconds

        case .onDate(let date):
            date
        }
    }
}

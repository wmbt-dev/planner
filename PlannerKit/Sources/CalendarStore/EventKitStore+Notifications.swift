import EventKit
import Foundation
import PlannerCore

extension EventKitStore {
    /// Whether the user still expects `event`: it is not cancelled, and not an invitation they declined.
    private static func isExpected(_ event: EKEvent) -> Bool {
        let invitee = event.hasAttendees ? event.attendees?.first(where: \.isCurrentUser) : nil
        return event.status != .canceled && invitee?.participantStatus != .declined
    }

    /// What notifications are planned from: the events between `start` and `end` with their alerts, and the open
    /// reminders due before `end`. Cancelled events and invitations the user declined are left out. Only reads.
    public func notificationSources(from start: Date, to end: Date) async -> NotificationSources {
        let found = store.events(matching: store.predicateForEvents(withStart: start, end: end, calendars: nil))
            .filter(Self.isExpected)
            .map { (snapshot: Self.snapshot(of: $0, findsCallLinks: false), alerts: $0.entryAlerts) }
        return NotificationSources(
            events: found.map(\.snapshot),
            alerts: Dictionary(found.map { ($0.snapshot.id, $0.alerts) }) { first, _ in first },
            reminders: await reminders(from: start, to: end, includesCompleted: false)
        )
    }
}

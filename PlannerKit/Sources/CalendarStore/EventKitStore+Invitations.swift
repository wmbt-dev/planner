import EventKit
import Foundation
import PlannerCore

extension EventKitStore {
    /// How far ahead invitations are looked for: a year, in seconds.
    private static let horizon = 31_536_000.0

    /// The invitations the user has not answered, of events that end after `now` and start within a year of it.
    ///
    /// EventKit cannot answer one: participants are read-only. See `SystemEventView` and `calendarAppURL(of:)`.
    public func pendingInvitations(from now: Date, calendar: Calendar = .current) -> [PendingInvitation] {
        // shortcut: reads every event of the year to find the few, narrow the range if the read gets slow.
        let events = events(from: now, to: now + Self.horizon, findsCallLinks: false)
        return PlannerCore.pendingInvitations(among: events, now: now, calendar: calendar)
    }

    /// The link that opens the event behind `entry` in Calendar, or `nil` when the calendar no longer has it.
    public func calendarAppURL(of entry: TimelineEntry) -> URL? {
        guard let event = try? existingEvent(entry) else {
            return nil
        }
        return PlannerCore.calendarAppURL(
            itemID: event.calendarItemIdentifier,
            occurrence: event.hasRecurrenceRules ? event.startDate : nil
        )
    }
}

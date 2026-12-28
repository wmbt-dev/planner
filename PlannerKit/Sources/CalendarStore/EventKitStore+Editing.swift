import EventKit
import Foundation
import PlannerCore

extension EventKitStore {
    internal static func eventKitSpan(_ span: EntryDetails.Span) -> EKSpan {
        span == .thisEvent ? .thisEvent : .futureEvents
    }

    /// The same search in any event store: the system's event view needs an event of a store on the main actor.
    internal static func occurrence(of entry: TimelineEntry, in store: EKEventStore) throws -> EKEvent {
        guard let source = EntryDetails.source(of: entry) else {
            throw MissingEntry()
        }
        // `event(withIdentifier:)` gives the first occurrence of a series, so the occurrence is searched by its start.
        let predicate = store.predicateForEvents(withStart: source.moment, end: source.moment + 1, calendars: nil)
        let found = store.events(matching: predicate).first { event in
            event.eventIdentifier == source.identifier && event.startDate == source.moment
        }
        guard let found else {
            throw MissingEntry()
        }
        return found
    }

    private static func name(of participant: EKParticipant) -> String {
        participant.name ?? participant.url.absoluteString.replacing("mailto:", with: "")
    }

    private static func status(_ status: EKParticipantStatus) -> EntryDetails.Status {
        switch status {
        case .accepted:
            .accepted

        case .declined:
            .declined

        case .delegated:
            .delegated

        case .pending:
            .pending

        case .tentative:
            .tentative

        default:
            .unknown
        }
    }

    /// Everything the editor shows of `entry`, or `nil` when the calendar no longer has it.
    /// Of a merged duplicate it is the first copy, the one the entry is named after.
    public func details(of entry: TimelineEntry) -> EntryDetails? {
        switch entry.kind {
        case .event:
            (try? existingEvent(entry)).map(details)

        case .reminder:
            (try? existingReminder(entry)).map { reminder in
                EntryDetails(
                    draft: .reminder(draft(of: reminder)),
                    isEditable: reminder.calendar?.allowsContentModifications ?? false,
                    isRepeating: reminder.hasRecurrenceRules
                )
            }
        }
    }

    /// Deletes `entry` from its calendar; of a repeating event, this occurrence or this and all later ones.
    public func delete(_ entry: TimelineEntry, span: EntryDetails.Span) throws {
        switch entry.kind {
        case .event:
            try store.remove(try existingEvent(entry), span: Self.eventKitSpan(span), commit: true)

        case .reminder:
            try store.remove(try existingReminder(entry), commit: true)
        }
    }

    /// The occurrence behind `entry`: the event with its identifier that starts at its moment.
    internal func existingEvent(_ entry: TimelineEntry) throws -> EKEvent {
        try Self.occurrence(of: entry, in: store)
    }

    internal func existingReminder(_ entry: TimelineEntry) throws -> EKReminder {
        // A reminder is one item, so its id is enough: an entry of the Reminders view has no due moment after it.
        let reminderID = ReminderItem.id(ofEntryID: entry.id)
        guard let reminder = store.calendarItem(withIdentifier: reminderID) as? EKReminder else {
            throw MissingEntry()
        }
        return reminder
    }

    private func details(of event: EKEvent) -> EntryDetails {
        EntryDetails(
            draft: .event(draft(of: event)),
            isEditable: event.calendar?.allowsContentModifications ?? false,
            isRepeating: event.hasRecurrenceRules,
            organizer: event.organizer.map(Self.name(of:)),
            invitees: (event.attendees ?? []).enumerated().map { index, attendee in
                EntryDetails.Participant(
                    id: index,
                    name: Self.name(of: attendee),
                    status: Self.status(attendee.participantStatus),
                    isCurrentUser: attendee.isCurrentUser
                )
            }
        )
    }
}

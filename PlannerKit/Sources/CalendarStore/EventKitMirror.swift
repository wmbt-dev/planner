import EventKit
import Foundation
import PlannerCore

/// The system calendars for one mirror pass. It lives and dies inside one call on the store's actor.
internal struct EventKitMirror: MirrorCalendars {
    internal let calendars: [CalendarInfo]
    private let store: EKEventStore
    /// The events the pass read, by snapshot id, so that the ones it changes are the ones it planned with.
    private var fetched: [String: EKEvent] = [:]

    internal init(calendars: [CalendarInfo], store: EKEventStore) {
        self.calendars = calendars
        self.store = store
    }

    internal mutating func events(in window: DateInterval, calendarIDs: [String]) -> [EventSnapshot] {
        let wanted = calendarIDs.compactMap { store.calendar(withIdentifier: $0) }
        // EventKit reads an empty list as every calendar.
        guard !wanted.isEmpty else {
            return []
        }
        let predicate = store.predicateForEvents(withStart: window.start, end: window.end, calendars: wanted)
        return store.events(matching: predicate).map { event in
            let snapshot = EventKitStore.snapshot(of: event, findsCallLinks: false)
            fetched[snapshot.id] = event
            return snapshot
        }
    }

    internal mutating func write(_ pass: MirrorPass, to calendarID: String) throws {
        do {
            guard let target = store.calendar(withIdentifier: calendarID) else {
                throw MirrorRefusal.targetMissing
            }
            for copy in pass.creates {
                let event = EKEvent(eventStore: store)
                event.calendar = target
                // A calendar that does not keep "show as" refuses the save when it is set.
                if target.supportedEventAvailabilities.contains(.busy) {
                    event.availability = .busy
                }
                try save(copy, to: event)
            }
            for update in pass.updates {
                try save(update.copy, to: try existing(update.target))
            }
            for copy in pass.deletes {
                try store.remove(try existing(copy), span: .thisEvent, commit: false)
            }
            try store.commit()
        } catch {
            // Nothing was committed; the store must not keep half a pass for the next commit.
            store.reset()
            throw error
        }
    }

    private func existing(_ snapshot: EventSnapshot) throws -> EKEvent {
        guard let event = fetched[snapshot.id] else {
            throw MissingEntry()
        }
        return event
    }

    /// Attendees, alerts and the link are never set: a copy cannot invite or remind anyone.
    private func save(_ copy: MirrorCopy, to event: EKEvent) throws {
        event.title = copy.title
        event.isAllDay = copy.isAllDay
        event.startDate = copy.start
        event.endDate = copy.end
        event.location = copy.location
        event.notes = copy.notes
        try store.save(event, span: .thisEvent, commit: false)
    }
}

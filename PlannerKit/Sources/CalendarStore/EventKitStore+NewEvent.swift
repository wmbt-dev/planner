import EventKit
import Foundation
import PlannerCore

extension EventKitStore {
    /// The calendar the system puts new events in, or `nil` when there is none or no access.
    public var defaultEventCalendarID: String? {
        store.defaultCalendarForNewEvents?.calendarIdentifier
    }

    /// What "show as" can be in a calendar with `mask`.
    internal static func availabilities(in mask: EKCalendarEventAvailabilityMask) -> [EventDraft.Availability] {
        EventDraft.Availability.allCases.filter { mask.contains(eventKit($0).mask) }
    }

    private static func eventKit(
        _ availability: EventDraft.Availability
    ) -> (value: EKEventAvailability, mask: EKCalendarEventAvailabilityMask) {
        switch availability {
        case .busy:
            (.busy, .busy)

        case .free:
            (.free, .free)

        case .tentative:
            (.tentative, .tentative)

        case .unavailable:
            (.unavailable, .unavailable)
        }
    }

    /// Creates the event of `draft`, or with `entry` writes what the draft changes on that event; for a repeating
    /// one, on this occurrence or on this and all later ones. Throws EventKit's error when it cannot be saved.
    public func save(
        _ draft: EventDraft,
        over entry: TimelineEntry? = nil,
        span: EntryDetails.Span = .thisEvent
    ) throws {
        let event = try entry.map(existingEvent) ?? EKEvent(eventStore: store)
        apply(DraftChanges(draft, since: entry == nil ? nil : self.draft(of: event)), to: event)
        do {
            try store.save(event, span: Self.eventKitSpan(span), commit: true)
        } catch {
            if entry != nil {
                // The store hands out the same object again; it must not keep what was not saved.
                event.reset()
            }
            throw error
        }
    }

    /// The fields of `event` as the editor shows them.
    internal func draft(of event: EKEvent) -> EventDraft {
        var draft = EventDraft(start: event.startDate, end: event.endDate)
        draft.title = event.title ?? ""
        draft.calendarID = event.calendar?.calendarIdentifier
        draft.isAllDay = event.isAllDay
        draft.location = event.location ?? ""
        draft.timeZoneID = event.timeZone?.identifier
        (draft.repeats, draft.repeatEnd) = event.entryRepeat
        draft.alerts = event.entryAlerts
        draft.availability = EventDraft.Availability.allCases.first { Self.eventKit($0).value == event.availability }
        draft.link = event.url?.absoluteString ?? ""
        draft.notes = event.notes ?? ""
        return draft
    }

    private func apply(_ changes: DraftChanges<EventDraft>, to event: EKEvent) {
        let draft = changes.draft
        changes.apply(\.trimmedTitle) { event.title = $0 }
        // Without a calendar the save throws EventKit's "no calendar" error.
        changes.apply(\.calendarID) { id in
            event.calendar = id.flatMap { store.calendar(withIdentifier: $0) }
        }
        changes.apply(\.isAllDay) { event.isAllDay = $0 }
        // An all-day event is on its day in every zone.
        changes.apply(\.timeZoneID) { id in
            if !draft.isAllDay {
                event.timeZone = id.flatMap(TimeZone.init(identifier:))
            }
        }
        changes.apply(\.start) { event.startDate = $0 }
        changes.apply(\.end) { event.endDate = $0 }
        changes.apply(\.location) { event.location = $0.isEmpty ? nil : $0 }
        changes.apply(\.repeats) { event.setRepeat($0, end: draft.repeatEnd) }
        changes.apply(\.repeatEnd) { event.setRepeat(draft.repeats, end: $0) }
        changes.apply(\.alerts) { event.setAlerts($0) }
        changes.apply(\.availability) { availability in
            // A calendar that does not keep "show as" refuses the save when it is set.
            let supported = Self.availabilities(in: event.calendar?.supportedEventAvailabilities ?? [])
            if let availability, supported.contains(availability) {
                event.availability = Self.eventKit(availability).value
            }
        }
        changes.apply(\.link) { _ in event.url = draft.url }
        changes.apply(\.notes) { event.notes = $0.isEmpty ? nil : $0 }
    }
}

import Foundation

/// An invitation the user has not answered, as the list of them shows it.
public struct PendingInvitation: Sendable, Hashable, Identifiable {
    /// The entry on the timeline of the day the event starts: a merged duplicate when other calendars have a copy.
    public let entry: TimelineEntry
    /// When the event starts; the entry of an all-day event has no time.
    public let start: Date

    public var id: String {
        entry.id
    }

    public init(entry: TimelineEntry, start: Date) {
        self.entry = entry
        self.start = start
    }
}

/// The invitations among `events` that the user has not answered and that have not ended by `now`, soonest first.
/// A repeating one is listed once, by its next occurrence, and so is one that several calendars have a copy of.
public func pendingInvitations(among events: [EventSnapshot], now: Date, calendar: Calendar) -> [PendingInvitation] {
    var series: Set<String> = []
    var entryIDs: Set<String> = []
    return sortedByStart(events).compactMap { event in
        guard event.needsAnswer, event.end > now,
              series.insert("\(event.calendarID) \(event.externalID ?? event.id)").inserted,
              let day = calendar.dateInterval(of: .day, for: event.start) else {
            return nil
        }
        // The same entry the timeline shows that day, so picking the invitation can select it there.
        let sameDay = events.filter { $0.start < day.end && $0.end >= day.start }
        let entry = dayEntries(events: sameDay, reminders: [], on: day, today: now, calendar: calendar)
            .first { $0.id == event.id || $0.copyIDs.values.contains(event.id) }
        guard let entry, entryIDs.insert(entry.id).inserted else {
            return nil
        }
        return PendingInvitation(entry: entry, start: event.start)
    }
}

/// The link that opens an event in Calendar on the Mac, where the user can answer its invitation.
/// `itemID` is EventKit's calendar item identifier; `occurrence` is the start of the one meant, for a repeating event.
///
/// The link is not documented: it is the one Calendar itself makes ("ical://ekevent/…?method=show&options=more").
public func calendarAppURL(itemID: String, occurrence: Date?) -> URL? {
    let stamp = occurrence.map { date in
        date.formatted(.iso8601.dateSeparator(.omitted).timeSeparator(.omitted)) + "/"
    }
    return URL(string: "ical://ekevent/\(stamp ?? "")\(itemID)?method=show&options=more")
}

import Foundation

/// The entries, series, reminder lists and calendars the user turned Planner's notifications off for.
/// App-side state, like hidden events: nothing is written to the calendar or to Reminders.
public struct Mutes: Sendable, Hashable, Codable {
    // shortcut: mutes of past events are never removed, prune by date once the list gets slow to save.
    internal var events: [HideKey] = []
    /// External identifiers, which the occurrences of a series share.
    internal var series: Set<String> = []
    /// Identifiers of reminders; a repeating reminder is muted as a whole.
    private var reminders: Set<String> = []
    /// The muted calendars and reminder lists.
    public var calendarIDs: Set<String> = []

    /// Nothing muted.
    public init() {
        // Every property has its default.
    }

    /// What Reminders knows the reminder behind `entry` by, whatever day it is due.
    private static func reminderID(of entry: TimelineEntry) -> String {
        EntryDetails.source(of: entry)?.identifier ?? entry.id
    }

    /// Mutes `entry` with every event merged into it: with `wholeSeries`, every occurrence of those events.
    /// An event the account has not named yet has no series to go by, and is muted alone.
    public mutating func mute(_ entry: TimelineEntry, wholeSeries: Bool = false) {
        unmute(entry)
        guard entry.kind == .event else {
            reminders.insert(Self.reminderID(of: entry))
            return
        }
        for key in entry.hideKeys {
            if wholeSeries, let seriesID = key.seriesID {
                series.insert(seriesID)
            } else {
                events.append(key)
            }
        }
    }

    /// Lifts the mute of `entry` and of its series. A muted calendar or list stays muted.
    public mutating func unmute(_ entry: TimelineEntry) {
        reminders.remove(Self.reminderID(of: entry))
        events.removeAll { saved in entry.hideKeys.contains { saved.matches($0) } }
        series.subtract(entry.hideKeys.compactMap(\.seriesID))
    }

    /// Whether `entry` is muted: by itself, by its series, or because every calendar it is in is muted.
    public func covers(_ entry: TimelineEntry) -> Bool {
        if coversCalendars(of: entry) {
            return true
        }
        return entry.kind == .event
            ? !entry.hideKeys.isEmpty && entry.hideKeys.allSatisfy(covers)
            : reminders.contains(Self.reminderID(of: entry))
    }

    /// Whether every calendar or list `entry` is in is muted, which unmuting the entry does not lift.
    public func coversCalendars(of entry: TimelineEntry) -> Bool {
        !entry.calendarIDs.isEmpty && entry.calendarIDs.allSatisfy(calendarIDs.contains)
    }

    /// Whether `event` is muted: by itself, by its series or by its calendar.
    public func covers(_ event: EventSnapshot, calendar: Calendar) -> Bool {
        calendarIDs.contains(event.calendarID) || covers(HideKey(event, calendar: calendar))
    }

    /// Whether `reminder` is muted: by itself or by its list.
    public func covers(_ reminder: ReminderSnapshot) -> Bool {
        calendarIDs.contains(reminder.calendarID) || reminders.contains(reminder.id)
    }

    /// `entries` with the muted ones marked.
    public func marking(_ entries: [TimelineEntry]) -> [TimelineEntry] {
        entries.map { original in
            var entry = original
            entry.isMuted = covers(original)
            return entry
        }
    }

    private func covers(_ key: HideKey) -> Bool {
        key.seriesID.map(series.contains) == true || events.contains { $0.matches(key) }
    }
}

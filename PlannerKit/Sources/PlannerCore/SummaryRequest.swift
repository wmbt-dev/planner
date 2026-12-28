import Foundation

private let hashStart: UInt64 = 0xcbf2_9ce4_8422_2325
private let hashPrime: UInt64 = 0x100_0000_01b3
private let hashRadix = 16

/// What goes to the language model for a summary: the days with their entries, and the facts worked out from
/// them here so that the model only has to word them.
///
/// Of an entry only the title, the times, the name of its calendar or list, the place, the name of its call
/// service and whether it is done or waits for an answer are sent. Hidden entries are left out; notes, invitees
/// and links are not part of a `TimelineEntry` and cannot leak.
public struct SummaryRequest: Sendable {
    /// An entry with the short id it has in the request.
    private typealias Numbered = (id: String, entry: TimelineEntry)

    /// A day to summarise.
    public struct Day: Sendable {
        /// Any moment of the day.
        public let date: Date
        /// The entries the user sees on that day.
        public let entries: [TimelineEntry]
        /// The forecast in words, when there is one.
        public let weather: String?

        public init(date: Date, entries: [TimelineEntry], weather: String? = nil) {
            self.date = date
            self.entries = entries
            self.weather = weather
        }
    }

    private struct Payload: Encodable {
        let scope: String
        let now: String?
        let locale: String
        let timeZone: String
        let days: [DayPayload]
    }

    private struct DayPayload: Encodable {
        let date: String
        let weekday: String
        let weather: String?
        let facts: Facts
        let entries: [Entry]
    }

    private struct Facts: Encodable {
        let events: Int
        let openReminders: Int
        let first: String?
        let last: String?
        let free: [Span]
        let overlaps: [[String]]
        let needsAnswer: [String]
        let overdue: [String]
    }

    private struct Span: Encodable {
        let start: String
        let end: String
    }

    private struct Entry: Encodable {
        let id: String
        let kind: String
        let title: String
        let start: String?
        let end: String?
        let allDay: Bool
        let calendar: String?
        let place: String?
        let call: String?
        let done: Bool
        let past: Bool
    }

    public let scope: SummaryScope
    /// The JSON to send.
    public let text: String
    /// Stands for what is sent, less the current time: the same key means the same days with the same entries,
    /// on this run of the app and the next.
    public let key: String
    /// The entries by the short id they have in `text`, to read the answer's mentions with.
    public let entries: [String: TimelineEntry]

    /// The request for `days` as they are at `now`.
    public init(
        scope: SummaryScope,
        days: [Day],
        now: Date,
        calendar: Calendar,
        locale: Locale,
        calendars: [CalendarInfo]
    ) {
        var numbered: [[Numbered]] = []
        var count = 0
        for day in days {
            let shown = day.entries
                .filter { !$0.isHidden }
                .sorted { ($0.interval?.start ?? day.date, $0.title) < ($1.interval?.start ?? day.date, $1.title) }
            numbered.append(shown.enumerated().map { offset, entry in ("e\(count + offset + 1)", entry) })
            count += shown.count
        }
        func json(now: Date?) -> String {
            let payload = Payload(
                scope: "\(scope)",
                now: now.map { $0.formatted(TextEntryPrompt.dateStyle(in: calendar.timeZone)) },
                locale: locale.identifier,
                timeZone: calendar.timeZone.identifier,
                days: zip(days, numbered).map { day, entries in
                    Self.payload(of: day, entries: entries, now: now, calendar: calendar, calendars: calendars)
                }
            )
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
            return (try? encoder.encode(payload)).flatMap { String(bytes: $0, encoding: .utf8) } ?? ""
        }
        self.scope = scope
        text = json(now: now)
        key = Self.stableHash(json(now: nil))
        entries = Dictionary(numbered.joined().map { ($0.id, $0.entry) }) { first, _ in first }
    }

    /// FNV-1a: `Hasher` gives another value on every launch, and the key is kept between launches.
    private static func stableHash(_ text: String) -> String {
        String(text.utf8.reduce(hashStart) { hash, byte in (hash ^ UInt64(byte)) &* hashPrime }, radix: hashRadix)
    }

    private static func payload(
        of day: Day,
        entries: [Numbered],
        now: Date?,
        calendar: Calendar,
        calendars: [CalendarInfo]
    ) -> DayPayload {
        let zone = calendar.timeZone
        let english = Date.FormatStyle(locale: Locale(identifier: "en_US"), timeZone: zone)
        let time = { (date: Date) in date.formatted(TextEntryPrompt.dateStyle(in: zone)) }
        return DayPayload(
            date: day.date.formatted(Date.ISO8601FormatStyle(timeZone: zone).year().month().day()),
            weekday: day.date.formatted(english.weekday(.wide)),
            weather: day.weather,
            facts: facts(of: day, entries: entries, now: now, calendar: calendar),
            entries: entries.map { id, entry in
                let isReminder = entry.kind == .reminder
                // A reminder is behind the user once it is due, an event once it has ended.
                let behind = isReminder ? entry.interval?.start : entry.interval?.end
                return Entry(
                    id: id,
                    kind: isReminder ? "reminder" : "event",
                    title: entry.title,
                    start: entry.interval.map { time($0.start) },
                    end: isReminder ? nil : entry.interval.map { time($0.end) },
                    allDay: entry.isAllDay,
                    calendar: calendars.first { $0.id == entry.calendarIDs.first }?.name,
                    place: entry.location,
                    call: entry.joinService,
                    done: isReminder && entry.isCompleted,
                    past: !entry.isAllDay && (now.flatMap { now in behind.map { $0 <= now } } ?? false)
                )
            }
        )
    }

    /// What the model must not work out itself. Only timed events count for the times, the free blocks (those
    /// the agenda rail names, less the ones that are over) and the overlaps: a reminder takes no time.
    private static func facts(of day: Day, entries: [Numbered], now: Date?, calendar: Calendar) -> Facts {
        let zone = calendar.timeZone
        let time = { (date: Date) in date.formatted(TextEntryPrompt.dateStyle(in: zone)) }
        let events = entries.filter { $0.entry.kind == .event }
        let timed = events.compactMap { id, entry in
            entry.isAllDay ? nil : entry.interval.map { (id: id, interval: $0) }
        }
        let interval = calendar.dateInterval(of: .day, for: day.date) ?? DateInterval(start: day.date, duration: 0)
        let free = agendaRailRows(events.map(\.entry), on: interval, now: .distantPast).compactMap { row in
            if case let .free(gap) = row, now.map({ gap.end > $0 }) ?? true {
                return Span(start: time(gap.start), end: time(gap.end))
            }
            return nil
        }
        let overlaps = timed.enumerated().flatMap { offset, first in
            timed.dropFirst(offset + 1)
                .filter { first.interval.start < $0.interval.end && $0.interval.start < first.interval.end }
                .map { [first.id, $0.id] }
        }
        return Facts(
            events: events.count,
            openReminders: entries.filter { $0.entry.kind == .reminder && !$0.entry.isCompleted }.count,
            first: timed.map(\.interval.start).min().map(time),
            last: timed.map(\.interval.end).max().map(time),
            free: free,
            overlaps: overlaps,
            needsAnswer: entries.filter(\.entry.needsAnswer).map(\.id),
            overdue: entries.filter { $0.entry.isOverdue && !$0.entry.isCompleted }.map(\.id)
        )
    }
}

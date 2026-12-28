import Foundation

/// A line of text as the language model read it: a draft for the form, and what the user should check in it.
public struct ParsedEntry: Sendable, Hashable {
    /// Something in the answer that could not be used, so the draft has the usual value in its place.
    public enum Problem: Sendable, Hashable {
        case endBeforeStart
        case noDate
        case unknownCalendar(String)

        /// What to tell the user.
        public var message: String {
            switch self {
            case .endBeforeStart:
                "The end came out before the start; check the times."

            case .noDate:
                "No date was found; check the times."

            case .unknownCalendar(let name):
                "Nothing named “\(name)” accepts new entries; check the calendar."
            }
        }
    }

    private static let secondsPerMinute = 60.0
    /// The repeats of `TextEntryPrompt.schema`.
    private static let repeats: [String: EntryRepeat] = [
        "daily": .daily, "weekly": .weekly, "monthly": .monthly, "yearly": .yearly,
    ]

    /// The draft, for the editor.
    public let draft: EntryDraft
    public let problems: [Problem]

    /// The problems as one line for the form, or `nil` when there are none.
    public var note: String? {
        problems.isEmpty ? nil : problems.map(\.message).joined(separator: " ")
    }

    /// One entry of the answer.
    /// - Parameters:
    ///   - day: The day on screen, which an event without a date goes to, as in `EventDraft`.
    ///   - calendars: Calendars and lists; a name in the answer has to be one of those that accept changes.
    private init(fields: TextEntryAnswer, day: Date, now: Date, calendar: Calendar, calendars: [CalendarInfo]) {
        let isReminder = fields.kind == "reminder"
        let targets = isReminder ? ReminderDraft.lists(in: calendars) : newEventCalendars(calendars)
        let target = fields.calendar.flatMap { name in
            targets.first { $0.name.caseInsensitiveCompare(name) == .orderedSame }
        }
        var found = [fields.calendar].compactMap(\.self).filter { _ in target == nil }.map(Problem.unknownCalendar)
        let style = TextEntryPrompt.dateStyle(in: calendar.timeZone)
        let readStart = fields.start.flatMap { try? Date($0, strategy: style) }

        if isReminder {
            var reminder = ReminderDraft(dueDay: readStart)
            reminder.title = fields.title
            reminder.listID = target?.id
            reminder.dueTime = fields.isAllDay ? nil : readStart
            draft = .reminder(reminder)
        } else {
            var event = EventDraft(day: day, now: now, calendar: calendar)
            event.title = fields.title
            event.calendarID = target?.id
            event.location = fields.location ?? ""
            event.repeats = Self.repeats[fields.repeats] ?? .never
            if let start = readStart {
                event.isAllDay = fields.isAllDay
                event.start = start
                let end = fields.end.flatMap { try? Date($0, strategy: style) }
                    ?? fields.durationMinutes.map { start + Double($0) * Self.secondsPerMinute }
                // Without a usable end the event keeps the usual length.
                if let end, end < start {
                    found.append(.endBeforeStart)
                } else {
                    event.end = end ?? event.end
                }
            } else {
                found.append(.noDate)
            }
            draft = .event(event)
        }
        problems = found
    }

    /// Reads the entries in the model's JSON `answer`, at least one. Throws when it is not the JSON of
    /// `TextEntryPrompt.schema`. The other parameters are those of an `EventDraft`, and the calendars and
    /// lists, of which only those that accept changes can be named.
    public static func all(
        answer: String,
        day: Date,
        now: Date,
        calendar: Calendar,
        calendars: [CalendarInfo]
    ) throws -> [Self] {
        let fields = try JSONDecoder().decode(TextEntryAnswer.List.self, from: Data(answer.utf8)).entries
        guard !fields.isEmpty else {
            throw CocoaError(.coderValueNotFound)
        }
        return fields.map { Self(fields: $0, day: day, now: now, calendar: calendar, calendars: calendars) }
    }
}

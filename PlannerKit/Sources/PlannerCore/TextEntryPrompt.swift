import Foundation

/// What goes to the language model with the user's line of text: the instructions and the schema of the answer.
public enum TextEntryPrompt {
    /// JSON schema of the answer, see `TextEntryAnswer.List`.
    public static let schema = """
        {
            "type": "object",
            "additionalProperties": false,
            "required": ["entries"],
            "properties": {"entries": {"type": "array", "items": {
                "type": "object",
                "additionalProperties": false,
                "required": [
                    "kind", "title", "start", "end", "durationMinutes", "isAllDay", "calendar", "location", "repeats"
                ],
                "properties": {
                    "kind": {"type": "string", "enum": ["event", "reminder"]},
                    "title": {"type": "string"},
                    "start": {"type": ["string", "null"]},
                    "end": {"type": ["string", "null"]},
                    "durationMinutes": {"type": ["integer", "null"]},
                    "isAllDay": {"type": "boolean"},
                    "calendar": {"type": ["string", "null"]},
                    "location": {"type": ["string", "null"]},
                    "repeats": {"type": "string", "enum": ["none", "daily", "weekly", "monthly", "yearly"]}
                }
            }}}
        }
        """

    /// Where the user's own wording of the rules is kept in the defaults; empty for `defaultRules`.
    public static let defaultsKey = "aiPrompt"

    /// The task and how each field of the answer is to be filled; the user can reword it in the settings.
    public static let defaultRules = """
        You turn one line of text from the user of a planner app into new calendar events and reminders: \
        one entry for each thing the text asks for, which is usually one. The user sees the result before \
        anything is saved.

        - kind: "reminder" for a task or something to remember; "event" for anything that takes place at a time.
        - title: short, in the language of the text, without the date, time, place or calendar named in it.
        - start: local time in that time zone as YYYY-MM-DDTHH:MM:SS, without an offset. Resolve relative dates \
        such as "tomorrow" from Now. null when the text names no date. For a reminder it is when it is due.
        - isAllDay: true when the text names a date without a time; start is then that date at 00:00:00.
        - end, durationMinutes: only what the text states, otherwise null. end has the format of start.
        - calendar: one of the names above, exactly as written there, only when the text names it; otherwise null.
        - location: the place, or null.
        - repeats: "none" unless the text asks for a repeat.
        """

    /// The instructions: the current moment, the names of the calendars and lists that take changes, and
    /// `rules`. Nothing else of the user's data is in them.
    public static func instructions(
        now: Date,
        calendar: Calendar,
        locale: Locale,
        calendars: [CalendarInfo],
        rules: String
    ) -> String {
        let zone = calendar.timeZone
        let weekday = now.formatted(
            Date.FormatStyle(locale: Locale(identifier: "en_US"), timeZone: zone).weekday(.wide)
        )
        let events = names(newEventCalendars(calendars))
        let lists = names(ReminderDraft.lists(in: calendars))
        return """
            Now: \(now.formatted(dateStyle(in: zone))) (\(weekday)), time zone \(zone.identifier), \
            locale \(locale.identifier).
            Calendars for events: \(events).
            Reminder lists: \(lists).

            \(rules)
            """
    }

    /// A line for the end of the instructions when the user clicked `slot` on the calendar to add the entry:
    /// a time named without a date is then on that day.
    public static func clicked(_ slot: Date, calendar: Calendar) -> String {
        "\n\nThe user clicked \(slot.formatted(dateStyle(in: calendar.timeZone))) on the calendar to add this: "
            + "a time the text names without a date is on that day, and not on the day of Now."
    }

    /// How dates are written to the model and read from its answer: local time in `zone`, without an offset.
    internal static func dateStyle(in zone: TimeZone) -> Date.ISO8601FormatStyle {
        Date.ISO8601FormatStyle(timeZone: zone)
            .year()
            .month()
            .day()
            .dateTimeSeparator(.standard)
            .time(includingFractionalSeconds: false)
    }

    private static func names(_ calendars: [CalendarInfo]) -> String {
        calendars.isEmpty ? "none" : calendars.map { "\"\($0.name)\"" }.joined(separator: ", ")
    }
}

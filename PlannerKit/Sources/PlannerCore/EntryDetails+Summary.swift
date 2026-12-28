import Foundation

extension EntryDetails {
    /// The notes as they are shown, without their HTML or Markdown.
    private static func plain(_ notes: String) -> String {
        FormattedNote(notes).blocks.map { String($0.text.characters) }.joined(separator: "\n")
    }

    /// The entry as plain text for the clipboard, a line each: the title, the date and time (or "All-day"), and
    /// where present the location, `callURL` and the notes, read as they are shown.
    public func summary(callURL: URL?, locale: Locale = .current, timeZone: TimeZone = .current) -> String {
        let when: String?
        let location: String
        let notes: String
        switch draft {
        case .event(let event):
            let style = Date.IntervalFormatStyle(
                date: .abbreviated,
                time: event.isAllDay ? .omitted : .shortened,
                locale: locale,
                timeZone: timeZone
            )
            let dates = (event.start..<event.end).formatted(style)
            when = event.isAllDay ? "\(dates), All-day" : dates
            location = event.location
            notes = event.notes

        case .reminder(let reminder):
            let style = Date.FormatStyle(
                date: .abbreviated,
                time: reminder.dueTime == nil ? .omitted : .shortened,
                locale: locale,
                timeZone: timeZone
            )
            // Of a saved reminder the time is the same moment as the day.
            when = (reminder.dueTime ?? reminder.dueDay)?.formatted(style)
            location = ""
            notes = reminder.notes
        }
        return [draft.title, when, location, callURL?.absoluteString, Self.plain(notes)]
            .compactMap { $0?.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
            .joined(separator: "\n")
    }
}

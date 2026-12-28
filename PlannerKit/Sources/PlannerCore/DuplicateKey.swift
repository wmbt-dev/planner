import Foundation

/// What makes two events the same event in different calendars: normalised title, start, end and the all-day flag.
internal struct DuplicateKey: Sendable, Hashable, Codable {
    private let title: String
    private let start: Date
    private let end: Date
    private let isAllDay: Bool

    internal init(_ event: EventSnapshot, calendar: Calendar) {
        title = event.title
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .folding(options: [.caseInsensitive, .diacriticInsensitive], locale: nil)
        isAllDay = event.isAllDay
        // All-day copies can differ by seconds between accounts, so they match by day.
        start = event.isAllDay ? floatingDay(of: event.start, calendar: calendar) : event.start
        end = event.isAllDay ? floatingDay(of: event.end, calendar: calendar) : event.end
    }
}

/// The day `date` falls on in `calendar`, as midnight GMT, so that an all-day event keeps its key in another time zone.
internal func floatingDay(of date: Date, calendar: Calendar) -> Date {
    var gmt = calendar
    gmt.timeZone = .gmt
    return gmt.date(from: calendar.dateComponents([.era, .year, .month, .day], from: date)) ?? date
}

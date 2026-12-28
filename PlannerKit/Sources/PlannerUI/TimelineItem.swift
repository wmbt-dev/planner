import PlannerCore
import SwiftUI

/// An entry with the colours and text its view needs, worked out once per model change.
internal struct TimelineItem: Equatable, Identifiable {
    private static let titleMix = 0.55

    internal let entry: TimelineEntry
    /// Colour of the first source calendar in the active set.
    internal let tint: Color
    /// One colour per source calendar when the entry is a merged duplicate, otherwise empty.
    internal let dots: [Color]
    /// Time range and location.
    internal let detail: String

    internal var id: String {
        entry.id
    }

    /// The tint moved towards the text colour, so a title in it reads on the card of a pale calendar too.
    internal var titleTint: Color {
        tint.mix(with: .primary, by: Self.titleMix)
    }

    internal init(entry: TimelineEntry, calendars: [CalendarInfo], activeIDs: Set<String>) {
        let sources = entry.calendarIDs.compactMap { id in calendars.first { $0.id == id } }
        let main = sources.first { activeIDs.contains($0.id) } ?? sources.first
        // A reminder has a time, not a range: its length on the grid is only for show.
        let time = entry.interval.map { interval in
            entry.kind == .reminder
                ? interval.start.formatted(date: .omitted, time: .shortened)
                : (interval.start..<interval.end).formatted(date: .omitted, time: .shortened)
        }
        self.entry = entry
        tint = main.map { Color(hex: $0.colorHex) } ?? .secondary
        dots = sources.count > 1 ? sources.map { Color(hex: $0.colorHex) } : []
        detail = [time, entry.location].compactMap(\.self).joined(separator: " · ")
    }
}

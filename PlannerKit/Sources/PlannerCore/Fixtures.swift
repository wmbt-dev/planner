import Foundation

/// Fixture data for the SwiftUI prototype and previews. Mirrors the day in `design/timeline-mockups.html`.
public enum Fixtures {
    private static let workID = "work"
    private static let personalID = "personal"
    private static let familyID = "family"
    private static let inboxID = "inbox"
    private static let quarterHour = 900.0
    /// Quarter-hour start slots of the stress day, 07:00 to 20:45.
    private static let stressSlots = 56
    /// Shares no factor with `stressSlots`, so the starts jump around and use every slot before repeating.
    private static let stressStride = 37
    /// The longest stress entry, in quarter hours.
    private static let stressMaxQuarters = 8
    private static let blue: UInt32 = 0x0A84FF
    private static let green: UInt32 = 0x34C759
    private static let orange: UInt32 = 0xFF9F0A
    private static let grey: UInt32 = 0x8E8E93

    private static let untimedEntries = [
        TimelineEntry(id: "birthday", title: "Anna's birthday", calendarIDs: [familyID], isAllDay: true),
        TimelineEntry(id: "invoice", title: "Send invoice", kind: .reminder, calendarIDs: [inboxID], isOverdue: true),
        TimelineEntry(id: "passport", title: "Renew passport", kind: .reminder, calendarIDs: [inboxID]),
    ]

    /// Calendars and reminder lists of the fixture account.
    public static let calendars = [
        CalendarInfo(id: workID, name: "Work", colorHex: blue),
        CalendarInfo(id: personalID, name: "Personal", colorHex: green),
        CalendarInfo(id: familyID, name: "Family", colorHex: orange),
        CalendarInfo(id: inboxID, name: "Inbox", colorHex: grey, isReminderList: true),
    ]

    /// Calendar sets; Work has no icon on purpose, to show the three-letter fallback.
    /// Reminders show in every set, so each one includes the Inbox list.
    public static let sets = [
        CalendarSet(
            id: "all",
            name: "Everything",
            symbolName: "calendar",
            code: "ALL",
            calendarIDs: [workID, personalID, familyID, inboxID]
        ),
        CalendarSet(
            id: "personal",
            name: "Personal",
            symbolName: "house",
            code: "PER",
            calendarIDs: [personalID, familyID, inboxID]
        ),
        CalendarSet(id: "work", name: "Work", symbolName: nil, code: "WRK", calendarIDs: [workID, inboxID]),
    ]

    /// Entries for the day that contains `date`: the strip items first, then the timed ones.
    public static func entries(on date: Date, calendar: Calendar = .current) -> [TimelineEntry] {
        func span(_ start: String, _ end: String) -> DateInterval {
            DateInterval(start: time(start, on: date, calendar: calendar), end: time(end, on: date, calendar: calendar))
        }
        return untimedEntries + morningEntries(span) + afternoonEntries(span)
    }

    /// A deterministic busy day of `count` timed entries with many overlaps, for scrolling and drag performance checks.
    /// Starts are spread over 07:00 to 20:45, so everything ends the same day.
    public static func stressEntries(on date: Date, count: Int, calendar: Calendar = .current) -> [TimelineEntry] {
        let firstStart = time("07:00", on: date, calendar: calendar)
        return (0..<max(count, 0)).map { index in
            let start = firstStart.addingTimeInterval(Double(index * stressStride % stressSlots) * quarterHour)
            let source = calendars[index % calendars.count]
            return TimelineEntry(
                id: "stress-\(index)",
                title: "Stress \(index)",
                kind: source.id == inboxID ? .reminder : .event,
                interval: DateInterval(start: start, duration: Double(1 + index % stressMaxQuarters) * quarterHour),
                calendarIDs: [source.id]
            )
        }
    }

    /// Wall-clock time as "HH:mm", so the fixture table reads like a schedule and holds on a DST change day.
    private static func time(_ clock: String, on date: Date, calendar: Calendar) -> Date {
        let parts = clock.split(separator: ":").compactMap { Int($0) }
        return calendar.date(bySettingHour: parts.first ?? 0, minute: parts.last ?? 0, second: 0, of: date) ?? date
    }

    private static func morningEntries(_ span: (String, String) -> DateInterval) -> [TimelineEntry] {
        [
            TimelineEntry(
                id: "standup",
                title: "Standup",
                interval: span("09:00", "09:30"),
                calendarIDs: [workID, personalID],
                joinService: "Zoom"
            ),
            TimelineEntry(
                id: "design-review",
                title: "Design review",
                interval: span("10:00", "11:30"),
                calendarIDs: [workID],
                location: "Room 4",
                joinService: "Meet",
                needsAnswer: true
            ),
            TimelineEntry(
                id: "dentist-call",
                title: "Dentist call",
                interval: span("10:30", "11:00"),
                calendarIDs: [personalID]
            ),
        ]
    }

    private static func afternoonEntries(_ span: (String, String) -> DateInterval) -> [TimelineEntry] {
        [
            TimelineEntry(
                id: "lunch",
                title: "Lunch with Mira",
                interval: span("12:30", "13:30"),
                calendarIDs: [personalID],
                location: "Café Lumen"
            ),
            TimelineEntry(
                id: "team-social",
                title: "Team social planning",
                interval: span("13:30", "14:00"),
                calendarIDs: [workID],
                isHidden: true
            ),
            TimelineEntry(
                id: "parcel",
                title: "Pick up parcel",
                kind: .reminder,
                interval: span("14:00", "14:30"),
                calendarIDs: [inboxID]
            ),
            TimelineEntry(
                id: "one-on-one",
                title: "1:1 with Sam",
                interval: span("15:00", "16:00"),
                calendarIDs: [workID],
                joinService: "Teams"
            ),
            TimelineEntry(id: "gym", title: "Gym", interval: span("17:30", "18:30"), calendarIDs: [personalID]),
        ]
    }
}

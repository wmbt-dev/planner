import Foundation
import PlannerCore
import Testing

private let secondsPerMinute = 60.0
private let secondsPerDay = 86_400.0
private let day = DateInterval(start: Date(timeIntervalSinceReferenceDate: 0), duration: secondsPerDay)

private func time(_ minutes: Int) -> Date {
    day.start.addingTimeInterval(Double(minutes) * secondsPerMinute)
}

/// Times are minutes after midnight. Entries are "start-end"; `now` past 1440 is another day.
/// Rows read as the entry's start, "free start-end" or "now".
@Test(arguments: [
    // In order of start; half an hour is no gap.
    ("600-660 540-570", 2_000, ["540", "600"]),
    // 45 minutes is a gap, 44 are not.
    ("540-570 615-660", 2_000, ["540", "free 570-615", "615"]),
    ("540-570 614-660", 2_000, ["540", "614"]),
    // From the latest end so far, not the end of the entry before.
    ("540-720 600-630 700-730 780-790", 2_000, ["540", "600", "700", "free 730-780", "780"]),
    // Now: before the first entry that starts after it, and before that entry's gap.
    ("540-570 900-960", 600, ["540", "now", "free 570-900", "900"]),
    ("540-570 900-960", 500, ["now", "540", "free 570-900", "900"]),
    // An entry that starts right now is not after now.
    ("600-630", 600, ["600", "now"]),
    // Last when nothing starts later, alone on an empty today, absent on another day.
    ("540-570", 1_000, ["540", "now"]),
    ("", 600, ["now"]),
    ("", 2_000, []),
])
internal func agendaRailRows(entries: String, now: Int, expected: [String]) {
    let timed = entries.split(separator: " ").map { $0.split(separator: "-").compactMap { Int($0) } }.map { span in
        TimelineEntry(id: "\(span[0])", title: "", interval: DateInterval(start: time(span[0]), end: time(span[1])))
    }
    // Untimed entries belong to the strip.
    let untimed = [
        TimelineEntry(id: "reminder", title: "", kind: .reminder),
        TimelineEntry(id: "all-day", title: "", interval: day, isAllDay: true),
    ]

    let rows = PlannerCore.agendaRailRows(untimed + timed, on: day, now: time(now))

    let shown = rows.map { row in
        switch row {
        case let .entry(entry):
            entry.id

        case let .free(gap):
            "free \(Int(gap.start.timeIntervalSince(day.start) / secondsPerMinute))"
                + "-\(Int(gap.end.timeIntervalSince(day.start) / secondsPerMinute))"

        case .now:
            "now"
        }
    }
    #expect(shown == expected)
}

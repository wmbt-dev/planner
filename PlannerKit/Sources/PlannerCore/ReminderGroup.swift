import Foundation

/// The reminders under one heading of a page of the Reminders view.
public struct ReminderGroup: Sendable, Hashable, Identifiable {
    /// What the reminders of a group have in common.
    public enum Heading: Sendable, Hashable {
        case completed
        /// Due on the day that starts at this moment, later than today.
        case day(Date)
        case noDate
        /// Every open reminder, when they are not ordered by due date.
        case open
        case overdue
        case today
        /// Due later than today, days not told apart.
        case upcoming
    }

    public let heading: Heading
    public let rows: [ReminderSection.Row]

    public var id: Heading {
        heading
    }
}

/// The groups of the page `scope` names, from the sections of the Reminders view: overdue, today, what comes
/// later, no date, completed; the empty ones left out. Upcoming has a group for each day, a list one for all.
/// With a `sort` other than by due date the open reminders are one group in that order, then the completed.
public func reminderGroups(
    _ sections: [ReminderSection],
    scope: ReminderScope,
    sort: ReminderSort,
    today: Date,
    calendar: Calendar
) -> [ReminderGroup] {
    let startOfToday = calendar.startOfDay(for: today)
    let tomorrow = calendar.date(byAdding: .day, value: 1, to: startOfToday) ?? startOfToday
    let all = sections.flatMap(\.rows)
    let rows: [ReminderSection.Row]
    switch scope {
    case .anytime:
        rows = all.filter { !$0.item.isCompleted && $0.due == nil }

    case .linked(let ids):
        rows = all.filter { ids.contains($0.item.externalID) }

    case .list(let listID):
        rows = sections.first { $0.id == listID }?.rows ?? []

    case .today:
        rows = all.filter { !$0.item.isCompleted && $0.due.map { $0 < tomorrow } ?? false }

    case .upcoming:
        rows = all.filter { !$0.item.isCompleted && $0.due.map { $0 >= tomorrow } ?? false }
    }
    if sort != .due {
        let ordered = rows.sorted { precedes($0, $1, by: sort) }
        return [
            ReminderGroup(heading: .open, rows: ordered.filter { !$0.item.isCompleted }),
            ReminderGroup(heading: .completed, rows: ordered.filter(\.item.isCompleted)),
        ]
        .filter { !$0.rows.isEmpty }
    }
    var groups: [(heading: ReminderGroup.Heading, rows: [ReminderSection.Row])] = []
    // In the order of a section, so every heading comes once.
    for row in rows.sorted(by: precedes) {
        let heading = heading(of: row, tomorrow: tomorrow, splitsDays: scope == .upcoming, calendar: calendar)
        if groups.last?.heading == heading {
            groups[groups.count - 1].rows.append(row)
        } else {
            groups.append((heading, [row]))
        }
    }
    return groups.map { ReminderGroup(heading: $0.heading, rows: $0.rows) }
}

/// Whether `first` comes before `second` by title or by when they were added; what is
/// equal in that falls back to the usual order.
private func precedes(_ first: ReminderSection.Row, _ second: ReminderSection.Row, by sort: ReminderSort) -> Bool {
    if sort == .created, first.item.created != second.item.created {
        return first.item.created ?? .distantPast > second.item.created ?? .distantPast
    }
    if sort == .createdLast, first.item.created != second.item.created {
        return first.item.created ?? .distantFuture < second.item.created ?? .distantFuture
    }
    if sort == .title {
        let order = first.item.title.localizedStandardCompare(second.item.title)
        if order != .orderedSame {
            return order == .orderedAscending
        }
    }
    return precedes(first, second)
}

private func heading(
    of row: ReminderSection.Row,
    tomorrow: Date,
    splitsDays: Bool,
    calendar: Calendar
) -> ReminderGroup.Heading {
    guard !row.item.isCompleted else {
        return .completed
    }
    guard let due = row.due else {
        return .noDate
    }
    if row.isOverdue {
        return .overdue
    }
    if due < tomorrow {
        return .today
    }
    return splitsDays ? .day(calendar.startOfDay(for: due)) : .upcoming
}

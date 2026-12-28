import Foundation

/// A stretch of the agenda: one day with its entries, or a run of days without any.
public struct AgendaItem: Sendable, Hashable, Identifiable {
    /// Start of the first day.
    public let first: Date
    /// Start of the last day; the same as `first` for a day with entries.
    public let last: Date
    public let entries: [TimelineEntry]

    public var id: Date {
        first
    }
}

/// Folds each run of days without entries into one item.
///
/// `today` always stands alone. A run ends with its month, so every loaded month takes some room in the list
/// and items keep their identity when another month is added.
public func agendaItems(
    _ days: [(day: Date, entries: [TimelineEntry])],
    today: Date,
    calendar: Calendar
) -> [AgendaItem] {
    var items: [AgendaItem] = []
    for (day, entries) in days {
        if entries.isEmpty,
           let run = items.last, run.entries.isEmpty,
           calendar.isDate(run.first, equalTo: day, toGranularity: .month),
           !calendar.isDate(day, inSameDayAs: today), !calendar.isDate(run.first, inSameDayAs: today) {
            items[items.count - 1] = AgendaItem(first: run.first, last: day, entries: [])
        } else {
            items.append(AgendaItem(first: day, last: day, entries: entries))
        }
    }
    return items
}

/// The months the agenda should hold, as the starts of the first and the last, while `visible` is on screen.
///
/// Stays at `loaded` until less than two months are left on either side of `visible`. Then it is four months on both
/// sides, which adds months at the near end and drops them at the far one.
public func agendaMonths(
    _ loaded: ClosedRange<Date>,
    showing visible: ClosedRange<Date>,
    calendar: Calendar
) -> ClosedRange<Date> {
    func month(_ offset: Int, from date: Date) -> Date {
        let moved = calendar.date(byAdding: .month, value: offset, to: date) ?? date
        return calendar.dateInterval(of: .month, for: moved)?.start ?? moved
    }
    let spare = 2
    let reach = 4
    if loaded.contains(month(-spare, from: visible.lowerBound)),
       loaded.contains(month(spare, from: visible.upperBound)) {
        return loaded
    }
    return month(-reach, from: visible.lowerBound)...month(reach, from: visible.upperBound)
}

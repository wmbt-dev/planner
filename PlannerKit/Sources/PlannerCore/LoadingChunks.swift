import Foundation

private let daysInWeek = 7

/// The days on screen in the portions they are read in, the portion around `focus` first and then outwards, the
/// earlier of two equally far ones first, so a large grid fills from where the user looks.
/// A month is read a week at a time and a year a month at a time; the shorter modes in one go.
public func loadingChunks(_ days: [Date], mode: ViewMode, around focus: Date, calendar: Calendar) -> [[Date]] {
    let sorted = Set(days).sorted()
    let chunks: [[Date]]
    switch mode {
    case .agenda, .day, .threeDays, .twoDays, .week:
        return sorted.isEmpty ? [] : [sorted]

    case .month:
        chunks = stride(from: 0, to: sorted.count, by: daysInWeek).map { start in
            Array(sorted[start..<min(start + daysInWeek, sorted.count)])
        }

    case .year:
        let byMonth = Dictionary(grouping: sorted) { calendar.dateInterval(of: .month, for: $0)?.start ?? $0 }
        chunks = byMonth.keys.sorted().compactMap { byMonth[$0] }
    }
    let day = calendar.startOfDay(for: focus)
    let center = chunks.firstIndex { $0.last.map { $0 >= day } ?? false } ?? max(chunks.count - 1, 0)
    return chunks.indices
        .sorted { (abs($0 - center), $0) < (abs($1 - center), $1) }
        .map { chunks[$0] }
}

import Foundation

/// One untimed entry in the strip above several days, across the neighbouring days it shows on.
public struct StripSpan: Sendable, Hashable, Identifiable {
    public let entryID: String
    /// Index of its first day among the days on screen.
    public let column: Int
    /// How many days it covers.
    public let length: Int
    /// The row it sits in, from the top.
    public let row: Int

    public var id: String {
        "\(entryID) \(column)"
    }

    public init(entryID: String, column: Int, length: Int, row: Int) {
        self.entryID = entryID
        self.column = column
        self.length = length
        self.row = row
    }
}

/// Joins an entry that shows on neighbouring days into one span, and packs the spans into rows: each goes into
/// the topmost row that is free from its first day on. Spans that start on the same day go longest first.
/// `columns` holds the ids of the untimed entries of each day on screen, in order.
public func stripSpans(_ columns: [[String]]) -> [StripSpan] {
    // Spans without their row yet.
    var runs: [StripSpan] = []
    for (column, ids) in columns.enumerated() {
        for id in ids {
            if let index = runs.firstIndex(where: { $0.entryID == id && $0.column + $0.length == column }) {
                let run = runs[index]
                runs[index] = StripSpan(entryID: id, column: run.column, length: run.length + 1, row: 0)
            } else {
                runs.append(StripSpan(entryID: id, column: column, length: 1, row: 0))
            }
        }
    }
    let ordered = runs.enumerated().sorted { first, second in
        (first.element.column, -first.element.length, first.offset)
            < (second.element.column, -second.element.length, second.offset)
    }
    // For each row, the first day that is free in it.
    var rowEnds: [Int] = []
    return ordered.map { _, run in
        let row = rowEnds.firstIndex { $0 <= run.column } ?? rowEnds.count
        if row == rowEnds.count {
            rowEnds.append(0)
        }
        rowEnds[row] = run.column + run.length
        return StripSpan(entryID: run.entryID, column: run.column, length: run.length, row: row)
    }
}

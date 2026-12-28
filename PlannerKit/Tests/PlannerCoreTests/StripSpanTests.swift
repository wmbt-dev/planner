import PlannerCore
import Testing

/// Days as words of entry ids; the expected spans as "id column length row".
@Test(arguments: [
    ("a | a | a", ["a 0 3 0"]),
    ("a | b | a", ["a 0 1 0", "b 1 1 0", "a 2 1 0"]),
    ("a | a b | a c", ["a 0 3 0", "b 1 1 1", "c 2 1 1"]),
    ("b a | a", ["a 0 2 0", "b 0 1 1"]),
    (" | a | a b |  | b", ["a 1 2 0", "b 2 1 1", "b 4 1 0"]),
    ("", []),
])
internal func entriesSpanTheirDaysAndPackIntoRows(days: String, expected: [String]) {
    let columns = days.split(separator: "|", omittingEmptySubsequences: false).map { day in
        day.split(separator: " ").map(String.init)
    }

    let spans = stripSpans(columns).map { "\($0.entryID) \($0.column) \($0.length) \($0.row)" }

    #expect(spans == expected)
}

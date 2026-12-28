import PlannerCore
import Testing

private let sets = ["all", "work", "home"].map { id in
    CalendarSet(id: id, name: id, symbolName: nil, code: "", calendarIDs: [])
}

/// Each row: the system reports the first set after the second while a Focus forces the third;
/// then it forces the fourth.
@Test(arguments: [
    // A Focus with a filter turns on, at launch or later.
    ["work", nil, nil, "work"],
    // The Focus ends: back to the user's own pick.
    [nil, "work", "work", nil],
    // Another Focus takes over, also after a pick by hand.
    ["home", "work", "work", "home"],
    ["home", "work", nil, "home"],
    // The same report again, as on every return to the app: nothing changes, and a pick by hand stays.
    ["work", "work", "work", "work"],
    ["work", "work", nil, nil],
    [nil, nil, nil, nil],
    // The built-in set can be a Focus's set too.
    ["all", nil, nil, "all"],
    // The filter names a set that was deleted.
    ["gone", nil, nil, nil],
    ["gone", "work", "work", nil],
] as [[String?]])
internal func focusFilterPicksTheSet(row: [String?]) {
    let forced = focusSetID(filter: row[0], last: row[1], forced: row[2], sets: sets)

    #expect(forced == row.last)
}

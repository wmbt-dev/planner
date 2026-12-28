import Foundation
import PlannerCore
import Testing

private func lists(_ ids: [String]) -> [CalendarInfo] {
    ids.map { CalendarInfo(id: $0, name: $0, colorHex: 0, isReminderList: true) }
}

@Test(arguments: [
    (["a", "b", "c"], [], ["a", "b", "c"]),
    (["a", "b", "c"], ["c", "a", "b"], ["c", "a", "b"]),
    // A list the order does not know, a new one, comes after those it knows.
    (["a", "b", "c"], ["c", "gone", "a"], ["c", "a", "b"]),
])
internal func listsFollowTheUsersOrder(ids: [String], order: [String], expected: [String]) {
    #expect(ReminderListOrder.sorted(lists(ids), by: order).map(\.id) == expected)
}

@Test(arguments: [
    ("a", "c", ["b", "c", "a"]),
    ("c", "a", ["c", "a", "b"]),
    ("b", "b", ["a", "b", "c"]),
    // Something else that was dragged, such as an entry of the timeline.
    ("entry", "b", ["a", "b", "c"]),
])
internal func aDraggedListTakesThePlaceOfTheOneItIsDroppedOn(id: String, target: String, expected: [String]) {
    #expect(ReminderListOrder.moving(id, onto: target, in: ["a", "b", "c"]) == expected)
}

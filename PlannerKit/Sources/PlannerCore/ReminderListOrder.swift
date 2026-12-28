import Foundation

/// The order the user gave the reminder lists by dragging them. Reminders keeps no order other apps can read,
/// so this one is the app's own.
public enum ReminderListOrder {
    /// Where the ids of the lists are kept in the defaults, in the user's order.
    public static let defaultsKey = "reminderListOrder"

    /// `lists` in the order of `ids`; a list that is not among them keeps its place after those that are.
    public static func sorted(_ lists: [CalendarInfo], by ids: [String]) -> [CalendarInfo] {
        let places = Dictionary(ids.enumerated().map { ($1, $0) }) { first, _ in first }
        return lists.enumerated()
            .sorted { first, second in
                let one = places[first.element.id] ?? ids.count + first.offset
                let other = places[second.element.id] ?? ids.count + second.offset
                return one < other
            }
            .map(\.element)
    }

    /// `ids` with `id` moved to the place of `target`, which moves on by one. Unchanged when either is not
    /// among them, or they are the same.
    public static func moving(_ id: String, onto target: String, in ids: [String]) -> [String] {
        guard id != target, let from = ids.firstIndex(of: id), let destination = ids.firstIndex(of: target) else {
            return ids
        }
        var moved = ids
        moved.remove(at: from)
        moved.insert(id, at: destination)
        return moved
    }
}

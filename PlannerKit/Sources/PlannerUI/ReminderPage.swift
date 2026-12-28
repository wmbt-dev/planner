import PlannerCore
import SwiftUI

/// A page of the Reminders view as its index lists it.
internal struct ReminderPage: Identifiable {
    internal let scope: ReminderScope
    internal let title: String
    internal let symbol: String
    /// The symbol on its tile, which is in the page's colour already.
    internal let tileSymbol: String
    internal let tint: Color
    /// How many open reminders it holds.
    internal let open: Int

    internal var id: ReminderScope {
        scope
    }

    /// Today, Upcoming and Anytime, which gather from every list.
    internal static func gathered(from sections: [ReminderSection]) -> [Self] {
        func page(_ scope: ReminderScope, _ title: String, _ symbol: String, _ tint: Color) -> Self {
            let groups = reminderGroups(sections, scope: scope, sort: .due, today: .now, calendar: .current)
            let count = groups.flatMap(\.rows).count
            return Self(scope: scope, title: title, symbol: symbol, tileSymbol: symbol, tint: tint, open: count)
        }
        return [
            // Not yellow: a tile in it has white text.
            page(.today, "Today", "star.fill", .orange),
            page(.upcoming, "Upcoming", "calendar", .red),
            page(.anytime, "Anytime", "square.stack.fill", .teal),
        ]
    }

    /// The emoji the name of `list` starts with, or else the symbol the user gave it in the app.
    private static func symbol(of list: CalendarInfo, in symbols: [String: String]) -> String? {
        ReminderListName.parts(of: list.name).emoji ?? symbols[list.id]
    }

    /// One page for each list, with the emoji its name starts with or the symbol the user gave it in `symbols`: without
    /// one a list is a dot in the index and the list symbol on a tile.
    internal static func lists(from sections: [ReminderSection], symbols: [String: String]) -> [Self] {
        sections.map { section in
            Self(
                scope: .list(section.id),
                title: ReminderListName.parts(of: section.list.name).title,
                symbol: symbol(of: section.list, in: symbols) ?? "circle.fill",
                tileSymbol: symbol(of: section.list, in: symbols) ?? "list.bullet",
                tint: Color(hex: section.list.colorHex),
                open: section.openCount
            )
        }
    }
}

import Foundation
import PlannerCore
import Testing

/// Thursday 24 December 2026, 00:00 UTC.
private let todaySeconds = 1_798_070_400.0
private let today = Date(timeIntervalSince1970: todaySeconds)
private let year = 2_026
private let december = 12
private let inbox = CalendarInfo(id: "inbox", name: "Inbox", colorHex: 0, isReminderList: true)
private let home = CalendarInfo(id: "home", name: "Home", colorHex: 0, isReminderList: true)

private func item(_ id: String, day: Int? = nil, list: String = "inbox", isCompleted: Bool = false) -> ReminderItem {
    let due = day.map { DateComponents(year: year, month: december, day: $0) }
    return ReminderItem(id: id, title: id, calendarID: list, due: due, isCompleted: isCompleted)
}

@Test(arguments: [
    (ReminderScope.today, ["overdue: yesterday", "today: today, today-home"]),
    (.upcoming, ["day: tomorrow", "day: next-week, next-week-home"]),
    (.anytime, ["noDate: undated"]),
    (
        .list("inbox"),
        ["overdue: yesterday", "today: today", "upcoming: tomorrow, next-week", "noDate: undated", "completed: done"]
    ),
    (.list("gone"), []),
    // The reminders linked with an event, from every list and completed too; one that is gone is left out.
    (.linked(["today-home", "done", "gone"]), ["today: today-home", "completed: done"]),
])
internal func pagesGroupTheirRemindersUnderHeadings(scope: ReminderScope, expected: [String]) throws {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = try #require(TimeZone(identifier: "UTC"))
    let sections = reminderSections(
        [
            item("done", day: 23, isCompleted: true),
            item("undated"),
            item("next-week", day: 31),
            item("next-week-home", day: 31, list: "home"),
            item("tomorrow", day: 25),
            item("today", day: 24),
            item("today-home", day: 24, list: "home"),
            item("yesterday", day: 23),
        ],
        lists: [inbox, home],
        showsCompleted: true,
        today: today + 3_600,
        calendar: calendar
    )

    let groups = reminderGroups(sections, scope: scope, sort: .due, today: today + 3_600, calendar: calendar)

    let shown = groups.map { group in
        let name = switch group.heading {
        case .category, .uncategorised:
            "category"

        case .completed:
            "completed"

        case .day:
            "day"

        case .noDate:
            "noDate"

        case .open:
            "open"

        case .overdue:
            "overdue"

        case .today:
            "today"

        case .upcoming:
            "upcoming"
        }
        return "\(name): \(group.rows.map(\.id).joined(separator: ", "))"
    }
    #expect(shown == expected)
}

@Test(arguments: [
    (ReminderSort.title, ["open: apple, Banana, cherry", "completed: done"]),
    // The newest first; one whose date is not known comes last.
    (.created, ["open: cherry, apple, Banana", "completed: done"]),
    (.createdLast, ["open: apple, cherry, Banana", "completed: done"]),
])
internal func anotherOrderPutsTheOpenRemindersInOneGroup(sort: ReminderSort, expected: [String]) {
    let made = { (id: String, age: Double?, isCompleted: Bool) in
        ReminderItem(
            id: id,
            title: id,
            calendarID: "inbox",
            isCompleted: isCompleted,
            created: age.map { today - $0 }
        )
    }
    let sections = reminderSections(
        [made("Banana", nil, false), made("cherry", 1, false), made("done", 0, true), made("apple", 2, false)],
        lists: [inbox],
        showsCompleted: true,
        today: today,
        calendar: Calendar(identifier: .gregorian)
    )

    let groups = reminderGroups(
        sections,
        scope: .list("inbox"),
        sort: sort,
        today: today,
        calendar: Calendar(identifier: .gregorian)
    )

    #expect(groups.map { "\($0.heading): \($0.rows.map(\.id).joined(separator: ", "))" } == expected)
}

@Test
internal func listIsGroupedByCategory() throws {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = try #require(TimeZone(identifier: "UTC"))
    func tagged(_ id: String, _ tags: [String], isCompleted: Bool = false) -> ReminderItem {
        ReminderItem(id: id, title: id, calendarID: "inbox", isCompleted: isCompleted, tags: tags)
    }
    let sections = reminderSections(
        [
            tagged("b", ["work", "urgent"]),
            tagged("loose", []),
            tagged("a", ["work"]),
            tagged("c", ["Home"]),
            tagged("done", ["work"], isCompleted: true),
            ReminderItem(id: "other", title: "other", calendarID: "home", tags: ["work"]),
        ],
        lists: [inbox, home],
        showsCompleted: true,
        today: today,
        calendar: calendar
    )

    let groups = categoryGroups(sections, listID: "inbox", sort: .title)

    #expect(groups.map(\.heading) == [.category("Home"), .category("work"), .uncategorised, .completed])
    #expect(groups.map { $0.rows.map(\.id) } == [["c"], ["a", "b"], ["loose"], ["done"]])
    #expect(categoryGroups(sections, listID: "gone", sort: .due).isEmpty)
}

@Test(arguments: [
    (String?.none, [["c"], ["a", "b"], ["loose"], ["done"]]),
    // Any of its tags, not only the category; completed ones too; a group left empty goes.
    ("work", [["a", "b"], ["done"]]),
    ("urgent", [["b"]]),
    // As it is spelled.
    ("home", []),
    ("gone", []),
])
internal func tagFilterKeepsTheRemindersWithTheTag(tag: String?, expected: [[String]]) {
    func tagged(_ id: String, _ tags: [String], isCompleted: Bool = false) -> ReminderItem {
        ReminderItem(id: id, title: id, calendarID: "inbox", isCompleted: isCompleted, tags: tags)
    }
    let sections = reminderSections(
        [
            tagged("b", ["work", "urgent"]),
            tagged("loose", []),
            tagged("a", ["work"]),
            tagged("c", ["Home"]),
            tagged("done", ["work"], isCompleted: true),
        ],
        lists: [inbox],
        showsCompleted: true,
        today: today,
        calendar: Calendar(identifier: .gregorian)
    )

    let groups = reminderGroups(categoryGroups(sections, listID: "inbox", sort: .title), tagged: tag)

    #expect(groups.map { $0.rows.map(\.id) } == expected)
}

/// An overdue reminder ticked a moment ago stays between the overdue ones around it, under their heading.
@Test
internal func tickedOverdueReminderKeepsItsGroupForAMoment() throws {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = try #require(TimeZone(identifier: "UTC"))
    let reminders = [
        item("earlier", day: 21),
        item("paid", day: 22, isCompleted: true),
        item("later", day: 23),
        item("today", day: 24),
    ]
    let groups = { (now: Date) in
        let sections = reminderSections(
            reminders,
            lists: [inbox],
            showsCompleted: false,
            today: now,
            calendar: calendar,
            ticked: ["paid": today]
        )
        return reminderGroups(sections, scope: .list("inbox"), sort: .due, today: now, calendar: calendar)
    }

    let ticked = groups(today + 0.5)
    #expect(ticked.map(\.heading) == [.overdue, .today])
    #expect(ticked.map { $0.rows.map(\.id) } == [["earlier", "paid", "later"], ["today"]])
    let after = groups(today + 1)
    #expect(after.map { $0.rows.map(\.id) } == [["earlier", "later"], ["today"]])
}

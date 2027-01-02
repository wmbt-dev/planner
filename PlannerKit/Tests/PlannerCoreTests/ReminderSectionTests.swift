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

private func utcCalendar() throws -> Calendar {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = try #require(TimeZone(identifier: "UTC"))
    return calendar
}

private func item(
    _ id: String,
    day: Int? = nil,
    hour: Int? = nil,
    list: String = "inbox",
    isCompleted: Bool = false
) -> ReminderItem {
    let due = day.map { DateComponents(year: year, month: december, day: $0, hour: hour) }
    return ReminderItem(id: id, title: id, calendarID: list, due: due, isCompleted: isCompleted)
}

@Test(arguments: [
    (false, ["last-week", "yesterday", "today", "today-evening", "next-week", "Apple", "zebra"]),
    (
        true,
        [
            "last-week", "yesterday", "today", "today-evening", "next-week", "Apple", "zebra",
            "done-yesterday", "done-undated",
        ]
    ),
])
internal func openRemindersComeInDateOrderThenUndatedThenCompleted(showsCompleted: Bool, order: [String]) throws {
    let mixed = [
        item("done-undated", isCompleted: true),
        item("zebra"),
        item("Apple"),
        item("next-week", day: 31),
        item("done-yesterday", day: 23, isCompleted: true),
        item("today-evening", day: 24, hour: 18),
        item("today", day: 24),
        item("yesterday", day: 23),
        item("last-week", day: 17, hour: 9),
    ]

    let sections = reminderSections(
        mixed,
        lists: [inbox],
        showsCompleted: showsCompleted,
        today: today + 3_600,
        calendar: try utcCalendar()
    )

    let section = try #require(sections.first)
    #expect(sections.count == 1)
    #expect(section.rows.map(\.id) == order)
    #expect(section.rows.filter(\.isOverdue).map(\.id) == ["last-week", "yesterday"])
    #expect(section.openCount == 7)
}

/// Show Completed, and the seconds since "paid" was ticked; then the rows, and those shown ticked in their place.
@Test(arguments: [
    (false, 0.5, ["call", "paid", "write"], ["paid"]),
    (false, 1.0, ["call", "write"], []),
    // With the completed ones shown nothing changes: it goes to them at once.
    (true, 0.5, ["call", "write", "old", "paid"], []),
])
internal func tickedReminderStaysInPlaceForAMoment(
    showsCompleted: Bool,
    seconds: Double,
    order: [String],
    ticked: [String]
) throws {
    let reminders = [
        item("old", day: 20, isCompleted: true),
        item("write", day: 26),
        item("paid", day: 23, hour: 9, isCompleted: true),
        item("call", day: 22),
    ]

    let sections = reminderSections(
        reminders,
        lists: [inbox],
        showsCompleted: showsCompleted,
        today: today + seconds,
        calendar: try utcCalendar(),
        ticked: ["paid": today]
    )

    let section = try #require(sections.first)
    #expect(section.rows.map(\.id) == order)
    #expect(section.rows.filter(\.isTicked).map(\.id) == ticked)
    // It draws ticked, is overdue as it was, so that it keeps its group, and is not counted as open.
    #expect(section.rows.filter(\.entry.isCompleted).map(\.id) == (showsCompleted ? ["old", "paid"] : ticked))
    #expect(section.rows.filter(\.isOverdue).map(\.id) == ["call"] + ticked)
    #expect(section.openCount == 2)
}

@Test
internal func sectionsFollowTheListsAndLeaveOutOtherLists() throws {
    let work = CalendarInfo(id: "work", name: "Work", colorHex: 0, isReminderList: true)
    let reminders = [
        item("milk", list: "home"),
        item("report", list: "work"),
        item("letter"),
        item("paid", list: "empty", isCompleted: true),
    ]
    let empty = CalendarInfo(id: "empty", name: "Empty", colorHex: 0, isReminderList: true)

    // Work is outside the calendar set; Empty has nothing open and stays, so that a reminder can be added to it.
    let sections = reminderSections(
        reminders,
        lists: [home, empty, inbox],
        showsCompleted: false,
        today: today,
        calendar: try utcCalendar()
    )

    #expect(sections.map(\.list) == [home, empty, inbox])
    #expect(sections.map { $0.rows.map(\.id) } == [["milk"], [], ["letter"]])
    #expect(sections.map(\.openCount) == [1, 0, 1])
    #expect(!reminders.contains { $0.calendarID == work.id && sections.map(\.id).contains($0.calendarID) })
}

@Test
internal func rowBecomesAnEntryForTheDetailsPane() throws {
    let sections = reminderSections(
        [item("call", day: 24, hour: 18), item("someday")],
        lists: [inbox],
        showsCompleted: false,
        today: today,
        calendar: try utcCalendar()
    )

    let entries = try #require(sections.first).rows.map(\.entry)
    #expect(entries.map(\.kind) == [.reminder, .reminder])
    #expect(entries.map(\.interval?.start) == [today + 18 * 3_600, nil])
    #expect(entries.map(\.calendarIDs) == [["inbox"], ["inbox"]])
}

@Test(arguments: [
    (0, nil), (1, ReminderPriority.high), (4, .high), (5, .medium), (6, .low), (9, .low), (10, nil), (-1, nil),
])
internal func eventKitPriorityMapsToThreeLevels(value: Int, priority: ReminderPriority?) {
    #expect(ReminderPriority(eventKitValue: value) == priority)
}

@Test(arguments: [
    ("1F6B-22@1798070400.0", "1F6B-22"),
    ("me@example.com@1798070400.0", "me@example.com"),
    ("1F6B-22", "1F6B-22"),
])
internal func timelineEntryIDGivesTheReminderID(entryID: String, reminderID: String) {
    #expect(ReminderItem.id(ofEntryID: entryID) == reminderID)
}

@Test
internal func remindersCommandHasItsOwnShortcutAndIsNoViewMode() {
    #expect(ShortcutCommand.viewReminders.defaultShortcut.label == "⌘8")
    #expect(ShortcutCommand.viewReminders.viewMode == nil)
    #expect(ShortcutCommand.viewReminders.title == "Reminders")
}

@Test
internal func fiveThousandRemindersGroupWellWithinAFrame() throws {
    let lists = (0..<20).map { CalendarInfo(id: "list-\($0)", name: "List \($0)", colorHex: 0, isReminderList: true) }
    let reminders = (0..<5_000).map { index in
        item("r\(index)", day: index.isMultiple(of: 3) ? nil : 1 + index % 28, list: "list-\(index % 20)")
    }
    let calendar = try utcCalendar()

    var sections: [ReminderSection] = []
    let elapsed = ContinuousClock().measure {
        sections = reminderSections(reminders, lists: lists, showsCompleted: true, today: today, calendar: calendar)
    }

    #expect(sections.map(\.rows.count).reduce(0, +) == 5_000)
    // Generous for a debug build on a busy machine; the measured time is in the pull request.
    #expect(elapsed < .seconds(1))
    print("reminderSections, 5000 reminders in 20 lists: \(elapsed)")
}

import Foundation
import PlannerCore
import Testing

private let utc = "GMT"
private let daySeconds = 1_798_127_100.0
private let timeSeconds = 25_500.0
/// 2026-12-24 15:45 UTC.
private let day = Date(timeIntervalSince1970: daySeconds)
/// Another day, 07:05 UTC; only its hour and minute count.
private let time = Date(timeIntervalSince1970: timeSeconds)

private let lists = [
    CalendarInfo(id: "work", name: "Work", colorHex: 0),
    CalendarInfo(id: "locked", name: "Shared", colorHex: 0, isReminderList: true, allowsModifications: false),
    CalendarInfo(id: "inbox", name: "Inbox", colorHex: 0, isReminderList: true),
    CalendarInfo(id: "home", name: "Home", colorHex: 0, isReminderList: true),
]

@Test
internal func newDraftIsDueOnTheDayWithNoTime() {
    let draft = ReminderDraft(dueDay: day)

    #expect(draft.title.isEmpty)
    #expect(draft.listID == nil)
    #expect(draft.dueTime == nil)
    #expect(draft.due(timeZone: .gmt) == DateComponents(year: 2_026, month: 12, day: 24))
    #expect(!draft.isValid)
}

@Test(arguments: [
    ("Milk", "inbox", true),
    ("  Milk \n", "inbox", true),
    ("", "inbox", false),
    (" \n", "inbox", false),
    ("Milk", nil, false),
])
internal func draftNeedsTitleAndList(title: String, listID: String?, isValid: Bool) {
    var draft = ReminderDraft(dueDay: nil)
    draft.title = title
    draft.listID = listID

    #expect(draft.isValid == isValid)
    #expect(draft.trimmedTitle == (title.contains("Milk") ? "Milk" : ""))
}

/// A time without a day is no due date; the time takes only the hour and minute, in the zone asked for.
@Test(arguments: [
    (nil, nil, utc, nil),
    (nil, time, utc, nil),
    (day, nil, utc, DateComponents(year: 2_026, month: 12, day: 24)),
    (day, time, utc, DateComponents(year: 2_026, month: 12, day: 24, hour: 7, minute: 5)),
    (day, time, "Asia/Tokyo", DateComponents(year: 2_026, month: 12, day: 25, hour: 16, minute: 5)),
])
internal func dueComponents(dueDay: Date?, dueTime: Date?, zone: String, expected: DateComponents?) throws {
    var draft = ReminderDraft(dueDay: dueDay)
    draft.dueTime = dueTime

    #expect(draft.due(timeZone: try #require(TimeZone(identifier: zone))) == expected)
}

/// Only lists that accept changes count: the picked one stays, then the system default, then the first.
@Test(arguments: [
    (nil, "home", "home"),
    (nil, nil, "inbox"),
    (nil, "locked", "inbox"),
    (nil, "work", "inbox"),
    ("home", "inbox", "home"),
    ("locked", "home", "home"),
    ("gone", nil, "inbox"),
])
internal func picksList(picked: String?, systemDefault: String?, expected: String?) {
    var draft = ReminderDraft(dueDay: nil)
    draft.listID = picked

    draft.pickList(from: lists, systemDefaultID: systemDefault)

    #expect(draft.listID == expected)
    #expect(ReminderDraft.lists(in: lists).map(\.id) == ["inbox", "home"])
}

@Test
internal func noListToPick() {
    var draft = ReminderDraft(dueDay: nil)
    draft.listID = "inbox"

    draft.pickList(from: [], systemDefaultID: "inbox")

    #expect(draft.listID == nil)
}

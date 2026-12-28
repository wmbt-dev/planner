import PlannerCore
import Testing

/// Work is read-only and Inbox is a reminder list, so neither can be the pick for new events; "gone" was deleted.
@Test(arguments: [
    ("home", "home"), ("family", "family"), ("work", nil), ("inbox", nil), ("gone", nil), ("", nil), (nil, nil),
] as [(String?, String?)])
internal func storedPickHoldsOnlyWhileItAcceptsNewEntries(stored: String?, expected: String?) {
    let calendars = [
        CalendarInfo(id: "work", name: "Work", colorHex: 0, allowsModifications: false),
        CalendarInfo(id: "home", name: "Home", colorHex: 0),
        CalendarInfo(id: "inbox", name: "Inbox", colorHex: 0, isReminderList: true),
        CalendarInfo(id: "family", name: "Family", colorHex: 0),
    ]

    #expect(NewEntryDefault.id(stored: stored, in: newEventCalendars(calendars)) == expected)
    #expect(NewEntryDefault.id(stored: stored, in: []) == nil)
}

/// The same for reminders: only a list that accepts changes holds.
@Test(arguments: [("inbox", "inbox"), ("home", nil), (nil, nil)] as [(String?, String?)])
internal func storedListHoldsOnlyWhileItIsAWritableList(stored: String?, expected: String?) {
    let calendars = [
        CalendarInfo(id: "home", name: "Home", colorHex: 0),
        CalendarInfo(id: "inbox", name: "Inbox", colorHex: 0, isReminderList: true),
    ]

    #expect(NewEntryDefault.id(stored: stored, in: ReminderDraft.lists(in: calendars)) == expected)
}

import Foundation
import PlannerCore
import Testing

private let hour = 3_600.0
private let now = Date(timeIntervalSinceReferenceDate: 0)
private let work = CalendarSet(id: "work", name: "Work", symbolName: nil, code: "WRK", calendarIDs: [])
private let sets = [
    CalendarSet(id: CalendarSet.everythingID, name: "Everything", symbolName: nil, code: "ALL", calendarIDs: []),
    work,
]

/// An entry that starts `start` hours after `now` and lasts an hour.
private func entry(
    _ title: String,
    _ kind: TimelineEntry.Kind = .event,
    start: Double = 1,
    hasCall: Bool = false,
    isHidden: Bool = false,
    isCompleted: Bool = false
) -> TimelineEntry {
    TimelineEntry(
        id: title,
        title: title,
        kind: kind,
        interval: DateInterval(start: now.addingTimeInterval(start * hour), duration: hour),
        joinService: hasCall ? "Zoom" : nil,
        callURL: hasCall ? URL(string: "https://zoom.us/j/1") : nil,
        isHidden: isHidden,
        isCompleted: isCompleted
    )
}

@Test(arguments: [
    // No entry: no entry commands.
    (nil, []),
    // Join only with a link to open; a tick only for a reminder; hide or unhide by what the entry is now.
    (entry("Standup", hasCall: true), ["Join Zoom: Standup", "Edit: Standup", "Hide: Standup", "Delete: Standup"]),
    (entry("Lunch"), ["Edit: Lunch", "Hide: Lunch", "Delete: Lunch"]),
    (entry("Lunch", isHidden: true), ["Edit: Lunch", "Unhide: Lunch", "Delete: Lunch"]),
    (entry("Milk", .reminder), ["Mark as Completed: Milk", "Edit: Milk", "Hide: Milk", "Delete: Milk"]),
    (
        entry("Milk", .reminder, isCompleted: true),
        ["Mark as Not Completed: Milk", "Edit: Milk", "Hide: Milk", "Delete: Milk"]
    ),
])
internal func paletteListsTheCommandsOfTheEntryFirst(entry: TimelineEntry?, expected: [String]) {
    let titles = paletteCommands(
        sets: sets,
        currentSetID: "work",
        showsHidden: false,
        showsCompleted: false,
        entry: entry
    )
    .map(\.title)

    #expect(Array(titles.prefix(expected.count)) == expected)
    #expect(titles.count == expected.count + ShortcutCommand.allCases.count - 2 + 1 + 5)
}

@Test(arguments: [
    (
        "work",
        false,
        ["Switch to Everything", "Go to Date", "Show Hidden Events", "Hide Completed Reminders", "Open Settings"]
    ),
    (
        "all",
        true,
        ["Switch to Work", "Go to Date", "Hide Hidden Events", "Show Completed Reminders", "Open Settings"]
    ),
    // A set that is gone: every set is offered.
    ("gone", false, ["Switch to Everything", "Switch to Work", "Go to Date", "Show Hidden Events"]),
])
internal func paletteListsOtherSetsAndTheHiddenToggle(currentSetID: String, showsHidden: Bool, expected: [String]) {
    // The toggles offer the opposite of what is on screen; completed reminders here show when hidden entries do not.
    let commands = paletteCommands(
        sets: sets,
        currentSetID: currentSetID,
        showsHidden: showsHidden,
        showsCompleted: !showsHidden,
        entry: nil
    )

    #expect(commands.map(\.title).joined(separator: "|").contains(expected.joined(separator: "|")))
    // Every command with a shortcut but the two that open the palette.
    #expect(commands.contains(.shortcut(.newEvent)))
    #expect(commands.contains(.shortcut(.viewYear)))
    #expect(commands.map(\.title).contains("New Reminders List"))
    #expect(!commands.contains(.shortcut(.commandPalette)))
    #expect(!commands.contains(.shortcut(.commandPaletteAlternate)))
}

@Test
internal func paletteEntryIsTheSelectionOrTheNextCall() {
    let ended = entry("Ended", start: -2, hasCall: true)
    let running = entry("Running", start: -0.5, hasCall: true)
    let later = entry("Later", start: 3, hasCall: true)
    let hidden = entry("Hidden", start: -0.75, hasCall: true, isHidden: true)
    let lunch = entry("Lunch", start: -0.25)
    let untimed = TimelineEntry(id: "untimed", title: "Untimed", callURL: URL(string: "https://zoom.us/j/2"))

    #expect(paletteEntry(selected: lunch, among: [later, running], now: now) == lunch)
    // The earliest call that has not ended; hidden, ended and untimed ones and entries without a call do not count.
    #expect(paletteEntry(selected: nil, among: [later, lunch, untimed, hidden, ended, running], now: now) == running)
    #expect(paletteEntry(selected: nil, among: [ended, later], now: now) == later)
    #expect(paletteEntry(selected: nil, among: [ended, lunch, hidden, untimed], now: now) == nil)
}

@Test(arguments: [
    // Nothing typed: everything, as given.
    ("", [
        "New Event", "New Reminder", "Next", "Go to Today", "Toggle Sidebar",
        "Go to Date", "Open Settings", "Show Hidden Events",
    ]),
    // The start of the title, then letters in order.
    ("ne", ["New Event", "New Reminder", "Next", "Open Settings", "Show Hidden Events"]),
    // Case and outer spaces do not count; a space inside does.
    ("  NEW ", ["New Event", "New Reminder"]),
    ("go to", ["Go to Today", "Go to Date"]),
    // The start of a word.
    ("today", ["Go to Today"]),
    ("date", ["Go to Date"]),
    ("hid", ["Show Hidden Events"]),
    // A word start beats letters in order, whatever the order given.
    ("set", ["Open Settings", "Show Hidden Events"]),
    // First letters of the words.
    ("nr", ["New Reminder"]),
    // Inside a word, then letters in order.
    ("ent", ["New Event", "Show Hidden Events", "Open Settings"]),
    ("zz", []),
])
internal func paletteMatchesAndRanksAQuery(query: String, expected: [String]) {
    let commands: [PaletteCommand] = [
        .shortcut(.newEvent), .shortcut(.newReminder), .shortcut(.nextDay), .shortcut(.today),
        .shortcut(.toggleSidebar), .goToDate, .openSettings, .showHidden(true),
    ]

    #expect(paletteCommands(commands, matching: query).map(\.title) == expected)
}

@Test(arguments: [
    ("14 February 2027", "2027-2-14"),
    ("March 5, 2027", "2027-3-5"),
    ("", "none"),
    ("standup", "none"),
])
internal func paletteReadsATypedDate(text: String, expected: String) {
    let day = paletteDate(from: text).map { Calendar.current.dateComponents([.year, .month, .day], from: $0) }
    #expect(day.map { "\($0.year ?? 0)-\($0.month ?? 0)-\($0.day ?? 0)" } ?? "none" == expected)
}

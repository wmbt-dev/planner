import Foundation

/// Something the command palette can run.
public enum PaletteCommand: Sendable, Hashable {
    /// Asks to confirm, then deletes an entry from its calendar.
    case delete(TimelineEntry)
    /// Opens an entry in the details panel, where its fields are edited.
    case edit(TimelineEntry)
    /// Asks for a day and puts it on screen.
    case goToDate
    /// Opens the call of an entry.
    case join(TimelineEntry)
    /// Reads the typed text as a new event or reminder and opens it in the editor.
    case newFromText(String)
    /// Asks for the name and colour of a new reminder list in the Reminders view.
    case newReminderList
    /// Opens the settings.
    case openSettings
    /// Hides an entry (`true`) or brings it back.
    case setHidden(Bool, TimelineEntry)
    /// A command that has a keyboard shortcut.
    case shortcut(ShortcutCommand)
    /// Draws completed reminders (`true`) or stops drawing them.
    case showCompleted(Bool)
    /// Draws hidden entries (`true`) or stops drawing them.
    case showHidden(Bool)
    /// Has the language model summarise today, tomorrow or the week; the palette shows the answer.
    case summarise(SummaryScope)
    /// Switches to a calendar set.
    case switchSet(CalendarSet)
    /// Ticks or unticks a reminder.
    case toggleCompleted(TimelineEntry)

    /// The name in the palette, which a query is matched against.
    public var title: String {
        switch self {
        case let .delete(entry):
            "Delete: \(entry.title)"

        case let .edit(entry):
            "Edit: \(entry.title)"

        case .goToDate:
            "Go to Date"

        case let .join(entry):
            "Join \(entry.joinService ?? "Call"): \(entry.title)"

        case let .newFromText(text):
            "New: \(text.trimmingCharacters(in: .whitespaces))"

        case .newReminderList:
            "New Reminders List"

        case .openSettings:
            "Open Settings"

        case let .setHidden(isHidden, entry):
            "\(isHidden ? "Hide" : "Unhide"): \(entry.title)"

        case let .showCompleted(shows):
            shows ? "Show Completed Reminders" : "Hide Completed Reminders"

        case let .showHidden(shows):
            shows ? "Show Hidden Events" : "Hide Hidden Events"

        case let .shortcut(command):
            command.title

        case let .summarise(scope):
            scope.title

        case let .switchSet(set):
            "Switch to \(set.name)"

        case let .toggleCompleted(entry):
            "\(entry.isCompleted ? "Mark as Not Completed" : "Mark as Completed"): \(entry.title)"
        }
    }
}

/// The entry the palette's entry commands act on: the selected one, or without a selection the first of `entries`
/// with a call that has not ended at `now` and is not hidden.
public func paletteEntry(selected: TimelineEntry?, among entries: [TimelineEntry], now: Date) -> TimelineEntry? {
    selected ?? entries
        .filter { $0.callURL != nil && !$0.isHidden }
        .compactMap { entry in entry.interval.map { (entry: entry, interval: $0) } }
        .filter { $0.interval.end > now }
        .min { ($0.interval.start, $0.entry.title) < ($1.interval.start, $1.entry.title) }?
        .entry
}

/// Every command the palette lists: those of `entry` first, then the commands with a shortcut, New List, the sets other
/// than the current one, and the rest. A command that cannot run in this state is left out.
public func paletteCommands(
    sets: [CalendarSet],
    currentSetID: String?,
    showsHidden: Bool,
    showsCompleted: Bool,
    entry: TimelineEntry?
) -> [PaletteCommand] {
    var commands: [PaletteCommand] = []
    if let entry {
        if entry.callURL != nil {
            commands.append(.join(entry))
        }
        if entry.kind == .reminder {
            commands.append(.toggleCompleted(entry))
        }
        commands += [.edit(entry), .setHidden(!entry.isHidden, entry), .delete(entry)]
    }
    // The palette is open already.
    commands += ShortcutCommand.allCases
        .filter { ![.commandPalette, .commandPaletteAlternate].contains($0) }
        .map(PaletteCommand.shortcut)
    commands.append(.newReminderList)
    commands += sets.filter { $0.id != currentSetID }.map(PaletteCommand.switchSet)
    return commands + [.goToDate, .showHidden(!showsHidden), .showCompleted(!showsCompleted), .openSettings]
}

/// The commands whose title matches `query`, best match first and otherwise in the order given.
///
/// Case and outer spaces do not count. From best to worst: the title starts with the query, a word of it does,
/// the first letters of its words do ("nr" for New Reminder), the title contains the query, the letters of the
/// query appear in the title in that order. An empty query matches everything.
public func paletteCommands(_ commands: [PaletteCommand], matching query: String) -> [PaletteCommand] {
    let typed = query.trimmingCharacters(in: .whitespaces).lowercased()
    guard !typed.isEmpty else {
        return commands
    }
    return commands.enumerated()
        .compactMap { offset, command in
            matchRank(of: typed, in: command.title.lowercased()).map { (rank: $0, offset: offset, command: command) }
        }
        .sorted { ($0.rank, $0.offset) < ($1.rank, $1.offset) }
        .map(\.command)
}

/// The day typed into the palette for Go to Date, such as "14 Feb", "next Friday" or "3/5/2027"; `nil` while
/// the text does not read as a date. The system's detector reads it, in the user's language and region.
public func paletteDate(from text: String) -> Date? {
    let detector = try? NSDataDetector(types: NSTextCheckingResult.CheckingType.date.rawValue)
    return detector?.firstMatch(in: text, range: NSRange(text.startIndex..., in: text))?.date
}

/// How well `typed` matches `title`, both in lower case: lower is better, `nil` is no match.
private func matchRank(of typed: String, in title: String) -> Int? {
    let letters = typed.filter { !$0.isWhitespace }
    let words = title.split { !$0.isLetter && !$0.isNumber }
    var rest = Substring(title)
    let hasLettersInOrder = letters.allSatisfy { letter in
        guard let found = rest.firstIndex(of: letter) else {
            return false
        }
        rest = rest[rest.index(after: found)...]
        return true
    }
    return [
        title.hasPrefix(typed),
        words.contains { $0.hasPrefix(typed) },
        String(words.compactMap(\.first)).hasPrefix(letters),
        title.contains(typed),
        hasLettersInOrder,
    ]
    .firstIndex(of: true)
}

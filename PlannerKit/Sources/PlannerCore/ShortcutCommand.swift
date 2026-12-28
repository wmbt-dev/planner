import Foundation

/// A command of the app that has a keyboard shortcut.
public enum ShortcutCommand: String, Sendable, CaseIterable, Codable, CodingKeyRepresentable {
    case commandPalette = "command_palette"
    case commandPaletteAlternate = "command_palette_alternate"
    case newEvent = "new_event"
    case newReminder = "new_reminder"
    case nextDay = "next_day"
    case previousDay = "previous_day"
    case refresh = "refresh"
    case search = "search"
    case today = "today"
    case toggleSidebar = "toggle_sidebar"
    case viewAgenda = "view_agenda"
    case viewDay = "view_day"
    case viewMonth = "view_month"
    case viewReminders = "view_reminders"
    case viewThreeDays = "view_three_days"
    case viewTwoDays = "view_two_days"
    case viewWeek = "view_week"
    case viewYear = "view_year"
    case zoomIn = "zoom_in"
    case zoomOut = "zoom_out"

    /// The commands that switch the view mode, in the order of `ViewMode.zoomOrder`.
    public static let viewCommands: [Self] = [
        .viewAgenda, .viewDay, .viewTwoDays, .viewThreeDays, .viewWeek, .viewMonth, .viewYear,
    ]

    private static let zoomTitles: [Self: String] = [.zoomIn: "Zoom In", .zoomOut: "Zoom Out"]
    /// Command-Plus sits on the key of the equals sign.
    private static let zoomShortcuts: [Self: Shortcut] = [.zoomIn: Shortcut("="), .zoomOut: Shortcut("-")]

    /// The mode the command switches to, or `nil` for any other command.
    public var viewMode: ViewMode? {
        Self.viewCommands.firstIndex(of: self).map { ViewMode.zoomOrder[$0] }
    }

    /// The name in the menu bar and in the settings.
    public var title: String {
        switch self {
        case .toggleSidebar:
            "Toggle Sidebar"

        case .search:
            "Search"

        case .today:
            "Go to Today"

        case .previousDay:
            "Previous"

        case .nextDay:
            "Next"

        case .newEvent:
            "New Event"

        case .newReminder:
            "New Reminder"

        case .commandPalette:
            "Command Palette"

        case .commandPaletteAlternate:
            "Command Palette (Second Shortcut)"

        case .viewReminders:
            "Reminders"

        case .refresh:
            "Refresh Calendars and Reminders"

        default:
            viewMode.map { "\($0.title) View" } ?? Self.zoomTitles[self] ?? ""
        }
    }

    /// The shortcut until the user records another.
    public var defaultShortcut: Shortcut {
        switch self {
        case .toggleSidebar:
            Shortcut("/")

        case .search:
            Shortcut("f")

        case .today:
            Shortcut("t")

        // Brackets as in Safari and Finder: Command with an arrow moves the cursor in a text field.
        case .previousDay:
            Shortcut("[")

        case .nextDay:
            Shortcut("]")

        case .newEvent:
            Shortcut("n")

        case .newReminder:
            Shortcut("n", [.option, .command])

        case .commandPalette:
            Shortcut("k")

        case .commandPaletteAlternate:
            Shortcut("p", [.shift, .command])

        case .refresh:
            Shortcut("r")

        // The key after the seven view modes.
        case .viewReminders:
            Shortcut("8")

        // Command-1 for the first mode, as in Calendar.
        default:
            Self.zoomShortcuts[self] ?? Shortcut(String((Self.viewCommands.firstIndex(of: self) ?? 0) + 1))
        }
    }

    /// The mode the command leaves a planner in that shows `mode`: its own for a view command, the next one
    /// with less time on screen for Zoom In or with more for Zoom Out, and `mode` for any other command.
    public func mode(from mode: ViewMode) -> ViewMode {
        switch self {
        case .zoomIn:
            mode.zoomed(by: -1)

        case .zoomOut:
            mode.zoomed(by: 1)

        default:
            viewMode ?? mode
        }
    }
}

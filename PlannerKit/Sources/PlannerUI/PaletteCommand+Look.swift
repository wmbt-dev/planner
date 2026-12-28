import PlannerCore
import SwiftUI

extension PaletteCommand {
    /// The heading the palette lists the command under while nothing is typed.
    internal var group: String {
        switch self {
        case .delete, .edit, .join, .setHidden, .toggleCompleted:
            "Selected Entry"

        case .newFromText:
            "New from Text"

        case .summarise:
            "Summary"

        case .switchSet:
            "Calendar Sets"

        default:
            "Commands"
        }
    }

    /// The colour of the command's icon, one per group; red for what cannot be undone.
    internal var tint: Color {
        switch self {
        case .delete:
            .red

        case .edit, .join, .setHidden, .toggleCompleted:
            .orange

        case .newFromText, .summarise:
            .green

        case .switchSet:
            .purple

        default:
            .blue
        }
    }

    internal var symbol: String {
        switch self {
        case .delete:
            "trash"

        case .edit:
            "pencil"

        case .goToDate:
            "calendar"

        case .join:
            "video.fill"

        case .newFromText:
            "sparkles"

        case .newReminderList:
            "list.bullet"

        case .openSettings:
            "gearshape.fill"

        case .setHidden, .showHidden:
            "eye"

        case let .shortcut(command):
            command.symbol

        case .summarise:
            "text.alignleft"

        case .switchSet:
            "square.stack.fill"

        case .showCompleted, .toggleCompleted:
            "checkmark"
        }
    }
}

extension ShortcutCommand {
    /// The icon of the command in the palette.
    internal var symbol: String {
        switch self {
        case .toggleSidebar:
            "sidebar.left"

        case .search:
            "magnifyingglass"

        case .today:
            "calendar.badge.clock"

        case .previousDay:
            "chevron.left"

        case .nextDay:
            "chevron.right"

        case .newEvent:
            "calendar.badge.plus"

        case .newReminder:
            "checklist"

        case .refresh:
            "arrow.clockwise"

        default:
            "rectangle.split.3x1"
        }
    }
}

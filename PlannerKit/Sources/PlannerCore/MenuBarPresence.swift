import Foundation

/// When the Mac app shows its menu bar item; the user picks one in the settings. Quit follows from it: the app
/// runs on after Quit only where the item is then there to reach it by.
public enum MenuBarPresence: String, Sendable, CaseIterable {
    /// The item is always there.
    case always = "always"
    /// The item is there only while the app runs without its Dock icon: after Quit, or opened at login.
    case inBackground = "background"
    /// No item.
    case never = "never"

    /// Where the user's pick is kept in the defaults. Not synced: it belongs to one Mac.
    public static let defaultsKey = "menuBarPresence"

    /// Whether Quit leaves the app running in the menu bar, and a launch at login starts it there.
    public var keepsRunningAfterQuit: Bool {
        self != .never
    }

    /// The pick in `defaults`; always, until the user picks another.
    public init(in defaults: UserDefaults) {
        self = defaults.string(forKey: Self.defaultsKey).flatMap(Self.init(rawValue:)) ?? .always
    }

    /// The pick after the system reports that the item left the menu bar. Never, when the item was to be there:
    /// the user dragged it out. Unchanged when the pick itself took it away, which the system reports alike.
    public func afterItemLeft(hasDockIcon: Bool) -> Self {
        showsItem(hasDockIcon: hasDockIcon) ? .never : self
    }

    /// Whether the item is in the menu bar while the app has its Dock icon or not.
    public func showsItem(hasDockIcon: Bool) -> Bool {
        switch self {
        case .always:
            true

        case .inBackground:
            !hasDockIcon

        case .never:
            false
        }
    }
}

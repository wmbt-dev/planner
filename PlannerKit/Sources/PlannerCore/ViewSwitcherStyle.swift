import Foundation

/// How the view-mode switcher in the toolbar looks; the user picks one in the settings.
public enum ViewSwitcherStyle: String, Sendable, CaseIterable {
    case scale = "Scale"
    case segments = "Segments"

    /// Where the user's pick is kept in the defaults.
    public static let defaultsKey = "viewSwitcherStyle"

    /// The name in the settings.
    public var title: String {
        rawValue
    }
}

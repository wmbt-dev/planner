import Foundation

/// How the wombat is drawn; the user picks one in the settings.
public enum WombatStyle: String, Sendable, CaseIterable {
    case line = "Line"
    case pixel = "Pixel"

    /// Where the user's pick is kept in the defaults.
    public static let defaultsKey = "wombatStyle"

    /// The name in the settings.
    public var title: String {
        rawValue
    }
}

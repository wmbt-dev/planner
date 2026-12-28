import Foundation

/// The shortcut of every command: the defaults with the user's changes on top.
public struct ShortcutMap: Sendable, Hashable, Codable {
    /// The user defaults key the changes are saved under.
    public static let defaultsKey = "shortcuts"

    /// Only the commands whose shortcut differs from the default.
    public private(set) var overrides: [ShortcutCommand: Shortcut] = [:]

    /// What to save under `defaultsKey`.
    public var data: Data {
        do {
            return try JSONEncoder().encode(self)
        } catch {
            assertionFailure("Shortcuts do not encode: \(error)")
            return Data()
        }
    }

    /// Every command on its default shortcut.
    public init() {
        // Every property has its default.
    }

    /// The map saved as `data`; the defaults when there is none or it cannot be read.
    public init(data: Data) {
        do {
            self = try JSONDecoder().decode(Self.self, from: data)
        } catch {
            self.init()
        }
    }

    /// The other commands on the shortcut of `command`; only one of them would fire.
    public func conflicts(with command: ShortcutCommand) -> [ShortcutCommand] {
        ShortcutCommand.allCases.filter { $0 != command && self[$0] == self[command] }
    }

    /// The shortcut of `command`. Setting the default one removes the user's change.
    public subscript(command: ShortcutCommand) -> Shortcut {
        get { overrides[command] ?? command.defaultShortcut }
        set { overrides[command] = newValue == command.defaultShortcut ? nil : newValue }
    }
}

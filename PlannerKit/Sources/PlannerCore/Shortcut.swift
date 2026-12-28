import Foundation

/// A key with its modifier keys, such as Command-F.
public struct Shortcut: Sendable, Hashable, Codable {
    /// The modifier keys of a shortcut.
    public struct Modifiers: OptionSet, Sendable, Hashable, Codable {
        /// The Control key.
        public static let control = Self(rawValue: 1 << 0)
        /// The Option key.
        public static let option = Self(rawValue: 1 << 1)
        /// The Shift key.
        public static let shift = Self(rawValue: 1 << 2)
        /// The Command key.
        public static let command = Self(rawValue: 1 << 3)

        public let rawValue: Int

        public init(rawValue: Int) {
            self.rawValue = rawValue
        }
    }

    /// Shortcuts the system or the standard menus already use; one of these on a command would not reach it.
    public static let system: Set<Self> = [
        Self("q"), Self("w"), Self("h"), Self("m"), Self(","), Self(" "), Self("\t"),
        Self("a"), Self("c"), Self("v"), Self("x"), Self("z"), Self("z", [.command, .shift]),
        Self("h", [.command, .option]), Self("f", [.command, .control]), Self("q", [.command, .control]),
        // New Window, which gave Command-N to New Event.
        Self("n", [.command, .shift]),
        Self("/", [.command, .shift]), Self("3", [.command, .shift]),
        Self("4", [.command, .shift]), Self("5", [.command, .shift]),
    ]
    /// Modifier symbols in the order the menus show them.
    private static let symbols: [(Modifiers, String)] = [
        (.control, "⌃"), (.option, "⌥"), (.shift, "⇧"), (.command, "⌘"),
    ]
    /// Keys that print nothing, as the system's key equivalents name them.
    private static let keyNames = [
        "\u{F700}": "↑", "\u{F701}": "↓", "\u{F702}": "←", "\u{F703}": "→",
        "\r": "↩", " ": "Space", "\t": "⇥", "\u{8}": "⌫", "\u{7F}": "⌦", "\u{1B}": "⎋",
    ]

    /// The character the key types without modifiers, in lower case.
    public let key: String
    public let modifiers: Modifiers

    /// How menus write the shortcut, such as "⇧⌘N".
    public var label: String {
        Self.symbols.filter { modifiers.contains($0.0) }.map(\.1).joined() + (Self.keyNames[key] ?? key.uppercased())
    }

    /// Whether the user may give it to a command: without Command or Control it would fire while typing.
    public var isRecordable: Bool {
        !key.isEmpty && !modifiers.isDisjoint(with: [.command, .control])
    }

    /// Creates a shortcut; `key` is one character in either case.
    public init(_ key: String, _ modifiers: Modifiers = .command) {
        self.key = key.lowercased()
        self.modifiers = modifiers
    }
}

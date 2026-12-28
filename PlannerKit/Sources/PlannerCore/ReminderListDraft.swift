import Foundation

/// A reminder list the user is about to create. Nothing is saved until the calendar store takes it.
public struct ReminderListDraft: Sendable, Hashable {
    /// A colour a new list can have.
    public struct Tint: Sendable, Hashable, Identifiable {
        public let name: String
        /// As 0xRRGGBB, the form `CalendarInfo.colorHex` uses.
        public let hex: UInt32

        public var id: UInt32 {
            hex
        }
    }

    /// Where the symbols of the lists are kept in the defaults, by the id of the list.
    public static let symbolsKey = "reminderListSymbols"
    private static let red: UInt32 = 0xFF3B30
    private static let orange: UInt32 = 0xFF9500
    private static let yellow: UInt32 = 0xFFCC00
    private static let green: UInt32 = 0x34C759
    /// The system's blue, which a new list starts with.
    private static let blue: UInt32 = 0x007AFF
    private static let purple: UInt32 = 0xAF52DE
    private static let brown: UInt32 = 0xA2845E

    /// What the form offers, in its order.
    public static let tints = [
        Tint(name: "Red", hex: red),
        Tint(name: "Orange", hex: orange),
        Tint(name: "Yellow", hex: yellow),
        Tint(name: "Green", hex: green),
        Tint(name: "Blue", hex: blue),
        Tint(name: "Purple", hex: purple),
        Tint(name: "Brown", hex: brown),
    ]

    /// As typed; `trimmedName` is what gets saved.
    public var name = ""
    public var colorHex = blue
    /// SF Symbol the app shows for the list, or `nil` for the usual one. Reminders keeps no icon other apps can
    /// read or set, so this one is the app's own.
    public var symbolName: String?

    /// The name without the white space around it.
    public var trimmedName: String {
        name.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// Whether the draft can be saved: it has a name.
    public var isValid: Bool {
        !trimmedName.isEmpty
    }

    /// Creates an empty draft in blue.
    public init() {
        // Nothing to set up: the properties have their defaults.
    }
}

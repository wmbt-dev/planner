import Foundation

/// How urgent a reminder is, when the user said so.
public enum ReminderPriority: Int, Sendable, Hashable, CaseIterable {
    case high = 3
    case low = 1
    case medium = 2

    /// EventKit counts from 1, the most urgent, to 9; 5 is medium and 0 means none.
    private static let eventKitMedium = 5
    private static let eventKitLowest = 9

    /// The name for assistive technologies and menus.
    public var title: String {
        switch self {
        case .low:
            "Low"

        case .medium:
            "Medium"

        case .high:
            "High"
        }
    }

    /// One to three exclamation marks, as Reminders shows a priority.
    public var marks: String {
        String(repeating: "!", count: rawValue)
    }

    /// The priority for EventKit's number, or `nil` for 0 and for numbers it does not use.
    public init?(eventKitValue value: Int) {
        guard (1...Self.eventKitLowest).contains(value) else {
            return nil
        }
        self = value < Self.eventKitMedium ? .high : value == Self.eventKitMedium ? .medium : .low
    }
}

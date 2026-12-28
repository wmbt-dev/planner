import Foundation

/// How often an entry repeats, as the editor offers it.
public enum EntryRepeat: Sendable, Hashable {
    /// A rule the editor cannot show, such as "the second Tuesday of every month". Saving leaves such a rule as it is.
    case custom
    case daily
    case everyTwoWeeks
    case monthly
    case never
    case weekly
    case yearly

    /// The unit of a rule, as EventKit counts it.
    public enum Frequency: Sendable, Hashable {
        case daily
        case monthly
        case weekly
        case yearly
    }

    /// What the editor offers, in menu order.
    public static let choices: [Self] = [.never, .daily, .weekly, .everyTwoWeeks, .monthly, .yearly]
    private static let twoWeeks = 2

    /// The name in the menu.
    public var title: String {
        switch self {
        case .custom:
            "Custom"

        case .daily:
            "Every Day"

        case .everyTwoWeeks:
            "Every 2 Weeks"

        case .monthly:
            "Every Month"

        case .never:
            "Never"

        case .weekly:
            "Every Week"

        case .yearly:
            "Every Year"
        }
    }

    /// The rule to save: its unit, and how many units pass between two occurrences. `nil` for `never` and `custom`.
    public var rule: (frequency: Frequency, interval: Int)? {
        switch self {
        case .custom, .never:
            nil

        case .daily:
            (.daily, 1)

        case .everyTwoWeeks:
            (.weekly, Self.twoWeeks)

        case .monthly:
            (.monthly, 1)

        case .weekly:
            (.weekly, 1)

        case .yearly:
            (.yearly, 1)
        }
    }

    /// The choice that stands for an existing rule. `isPlain` is false when the rule says more than a unit and an
    /// interval, such as days of the week or a number of occurrences.
    public init(frequency: Frequency, interval: Int, isPlain: Bool) {
        let match = Self.choices.first { choice in
            choice.rule.map { $0 == (frequency, interval) } ?? false
        }
        self = isPlain ? match ?? .custom : .custom
    }
}

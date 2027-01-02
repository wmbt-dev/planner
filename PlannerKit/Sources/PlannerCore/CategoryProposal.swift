import Foundation

/// A category proposed for a reminder; nothing is written before the user has seen it.
public struct CategoryProposal: Sendable, Hashable, Identifiable {
    public let reminder: ReminderItem
    /// As one tag, see `ReminderTags.tag(from:)`.
    public let category: String

    public var id: String {
        reminder.id
    }
}

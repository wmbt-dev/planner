import Foundation

/// A Sendable copy of one reminder for the Reminders view: with or without a due date, open or completed.
public struct ReminderItem: Sendable, Hashable, Identifiable {
    public let id: String
    public let title: String
    /// Gregorian, as EventKit gives it, or `nil` for no due date. No hour means due on a day, not at a time.
    public let due: DateComponents?
    public let calendarID: String
    public let priority: ReminderPriority?
    public var isCompleted: Bool
    /// When it was added to Reminders, if that is known.
    public let created: Date?
    /// What a link names the reminder by: the account's identifier, the same on every device of the account.
    /// The `id` where the account gave none.
    public let externalID: String
    /// The tags of its notes, see `ReminderTags`.
    public let tags: [String]

    /// The first of its tags; `nil` for none.
    public var category: String? {
        tags.first
    }

    public init(
        id: String,
        title: String,
        calendarID: String,
        due: DateComponents? = nil,
        priority: ReminderPriority? = nil,
        isCompleted: Bool = false,
        created: Date? = nil,
        externalID: String? = nil,
        tags: [String] = []
    ) {
        self.id = id
        self.title = title
        self.due = due
        self.calendarID = calendarID
        self.priority = priority
        self.isCompleted = isCompleted
        self.created = created
        self.externalID = externalID ?? id
        self.tags = tags
    }

    /// The id of the reminder behind a timeline entry, whose own id adds "@" and the due date.
    public static func id(ofEntryID entryID: String) -> String {
        entryID.lastIndex(of: "@").map { String(entryID[..<$0]) } ?? entryID
    }

    /// The title to save when the user typed `typed` over `title`, the one the field opened with: without the
    /// white space around it, or `nil` when that is empty or no other title than before, white space aside.
    public static func title(typed: String, over title: String) -> String? {
        let trimmed = typed.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty || trimmed == title.trimmingCharacters(in: .whitespacesAndNewlines) ? nil : trimmed
    }
}

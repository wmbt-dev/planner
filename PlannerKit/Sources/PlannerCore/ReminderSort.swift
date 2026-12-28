/// How the reminders of a page of the Reminders view are ordered.
public enum ReminderSort: String, Sendable, CaseIterable, Identifiable {
    /// By when they were added, the newest first, in one run.
    case created = "Created"
    /// By when they are due, which is also when their alert goes off, under headings; the usual order.
    /// By when they were added, the oldest first, in one run.
    case createdLast = "CreatedLast"
    case due = "Due"
    /// By title, in one run.
    case title = "Title"

    /// The order of the menu.
    public static let allCases: [Self] = [.due, .title, .created, .createdLast]
    /// Where the choice is kept in the defaults.
    public static let defaultsKey = "reminderSort"

    public var id: Self {
        self
    }

    /// The name in the menu.
    public var title: String {
        switch self {
        case .created:
            "Newest First"

        case .createdLast:
            "Newest Last"

        case .due:
            "Due Date"

        case .title:
            "Title"
        }
    }
}

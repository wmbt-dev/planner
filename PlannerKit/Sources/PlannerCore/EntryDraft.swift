import Foundation

/// What the editor is opened with: an event or a reminder, new or read from the calendar.
public enum EntryDraft: Sendable, Hashable {
    case event(EventDraft)
    case reminder(ReminderDraft)

    /// Which of the two it is.
    public var kind: TimelineEntry.Kind {
        switch self {
        case .event:
            .event

        case .reminder:
            .reminder
        }
    }

    /// The title as typed.
    public var title: String {
        get {
            switch self {
            case .event(let event):
                event.title

            case .reminder(let reminder):
                reminder.title
            }
        }
        set {
            switch self {
            case .event(var event):
                event.title = newValue
                self = .event(event)

            case .reminder(var reminder):
                reminder.title = newValue
                self = .reminder(reminder)
            }
        }
    }

    /// The notes as typed.
    public var notes: String {
        switch self {
        case .event(let event):
            event.notes

        case .reminder(let reminder):
            reminder.notes
        }
    }

    /// Whether the draft can be saved.
    public var isValid: Bool {
        switch self {
        case .event(let event):
            event.isValid

        case .reminder(let reminder):
            reminder.isValid
        }
    }
}

/// The link typed into a URL field, or `nil` when the field is empty or cannot be a link.
/// A bare host such as "example.com" gets "https".
internal func typedLink(_ text: String) -> URL? {
    let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
    guard !trimmed.isEmpty, let url = URL(string: trimmed, encodingInvalidCharacters: false) else {
        return nil
    }
    return url.scheme == nil ? URL(string: "https://\(trimmed)", encodingInvalidCharacters: false) : url
}

/// Whether a URL field can be saved: empty, or a link.
internal func isLinkOrEmpty(_ text: String) -> Bool {
    text.allSatisfy(\.isWhitespace) || typedLink(text) != nil
}

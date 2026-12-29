/// A page of the Reminders view: what is due by today, what is due later, what has no date, one list, or the
/// reminders linked with one event.
public enum ReminderScope: Sendable, Hashable {
    case anytime
    /// The reminders with these `ReminderItem.externalID`s, open or completed, from every list.
    case linked([String])
    case list(String)
    case today
    case upcoming
}

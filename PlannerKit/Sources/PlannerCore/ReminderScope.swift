/// A page of the Reminders view: what is due by today, what is due later, what has no date, or one list.
public enum ReminderScope: Sendable, Hashable {
    case anytime
    case list(String)
    case today
    case upcoming
}

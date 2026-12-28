import Foundation

/// The alerts of a reminder after its due moment went from `old` to `new`.
///
/// Reminders keeps an alert at the due time and shows the reminder by it, so that alert follows the due time;
/// a reminder with no alert gets one when it is given a time. Other alerts stay as they are.
public func alertsFollowingDue(_ alerts: [EntryAlert], from old: Date?, to new: Date?, isTimed: Bool) -> [EntryAlert] {
    guard old != new, let new else {
        return alerts
    }
    if alerts.isEmpty {
        return isTimed ? [.onDate(new)] : []
    }
    return alerts.map { $0 == old.map(EntryAlert.onDate) ? .onDate(new) : $0 }
}

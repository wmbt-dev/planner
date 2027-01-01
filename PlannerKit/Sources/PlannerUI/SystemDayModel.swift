import CalendarStore
import NotificationStore

/// A model on the system calendars, for the app to share between its windows and its settings:
/// the app target cannot name the store itself.
@preconcurrency
@MainActor
public func systemDayModel() -> DayModel {
    // Here, because the app makes its model while it launches: a tap on a notification that launched it arrives.
    LocalNotifications.shared.listen()
    let model = DayModel(store: EventKitStore())
    BackgroundRefresh.follow(model)
    return model
}

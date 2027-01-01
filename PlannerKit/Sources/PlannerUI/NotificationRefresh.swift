import NotificationStore
import PlannerCore
import SwiftUI

/// Keeps the scheduled notifications in step with the mutes and the settings, and plans them again when the app
/// leaves the screen; `BackgroundRefresh` follows the calendar. Opens the day of a notification the user tapped.
internal struct NotificationRefresh: ViewModifier {
    internal let model: DayModel

    @AppStorage(NotificationPlan.enabledKey)
    private var isOn = false
    @AppStorage(NotificationPlan.leadKey)
    private var lead = NotificationPlan.defaultLead
    @Environment(\.scenePhase)
    private var scenePhase

    /// Changes whenever the schedule may have.
    private var trigger: Int {
        var hasher = Hasher()
        hasher.combine(isOn)
        hasher.combine(lead)
        hasher.combine(model.saved)
        hasher.combine(scenePhase)
        return hasher.finalize()
    }

    internal func body(content: Content) -> some View {
        content
            .onChange(of: trigger, initial: true) { BackgroundRefresh.replan(model) }
            .task {
                for await url in LocalNotifications.shared.taps {
                    if let day = DayLink.day(from: url, calendar: .current) {
                        model.show(day)
                    }
                }
            }
    }
}

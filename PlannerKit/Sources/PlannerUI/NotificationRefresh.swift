import CalendarStore
import Combine
import NotificationStore
import PlannerCore
import SwiftUI

/// Keeps the scheduled notifications in step with the calendar: when its data, the mutes or the settings change
/// and when the app leaves the screen. Opens the day of a notification the user tapped.
internal struct NotificationRefresh: ViewModifier {
    private static let debounceSeconds = 2.0
    /// The database, the date or the time zone changed. A sync posts bursts, hence the debounce.
    private static let changes = Publishers.MergeMany(
        [EventKitStore.changedNotification, .NSCalendarDayChanged, .NSSystemTimeZoneDidChange]
            .map { NotificationCenter.default.publisher(for: $0) }
    )
    .debounce(for: .seconds(debounceSeconds), scheduler: DispatchQueue.main)

    internal let model: DayModel

    @AppStorage(NotificationPlan.enabledKey)
    private var isOn = false
    @AppStorage(NotificationPlan.leadKey)
    private var lead = NotificationPlan.defaultLead
    @Environment(\.scenePhase)
    private var scenePhase
    @State private var changeCount = 0

    /// Changes whenever the schedule may have.
    private var trigger: Int {
        var hasher = Hasher()
        hasher.combine(isOn)
        hasher.combine(lead)
        hasher.combine(model.saved)
        hasher.combine(scenePhase)
        hasher.combine(changeCount)
        return hasher.finalize()
    }

    internal func body(content: Content) -> some View {
        content
            .onReceive(Self.changes) { _ in changeCount += 1 }
            .task(id: trigger) { await model.refreshNotifications(isOn: isOn, lead: lead) }
            .task {
                for await url in LocalNotifications.shared.taps {
                    if let day = DayLink.day(from: url, calendar: .current) {
                        model.show(day)
                    }
                }
            }
    }
}

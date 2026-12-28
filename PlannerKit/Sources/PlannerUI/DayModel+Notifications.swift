import Foundation
import NotificationStore
import PlannerCore

extension DayModel {
    /// What the user muted Planner's notifications for.
    internal var mutes: Mutes {
        saved.mutes
    }

    /// Mutes Planner's notifications for `entry`, or with `wholeSeries` for every occurrence of it.
    /// Nothing is written to the calendar.
    internal func mute(_ entry: TimelineEntry, wholeSeries: Bool) {
        updateMutes { $0.mute(entry, wholeSeries: wholeSeries) }
    }

    /// Lifts the mute of `entry` and of its series.
    internal func unmute(_ entry: TimelineEntry) {
        updateMutes { $0.unmute(entry) }
    }

    /// Changes the mutes, saves them and marks the loaded entries again.
    internal func updateMutes(_ change: (inout Mutes) -> Void) {
        updateSaved { change(&$0.mutes) }
        days = days.mapValues(saved.marking)
    }

    /// Takes the hidden and muted events another device changed, and marks the loaded entries again. On a first
    /// run, hands this device's own to the sync.
    internal func takeSyncedMarks() {
        guard SyncedMarks(data: UserDefaults.standard.data(forKey: SyncedMarks.defaultsKey)) != saved.synced else {
            return
        }
        updateSaved { _ in
            // Nothing to change: the read takes them in, and the save has them for the widgets.
        }
        days = days.mapValues(saved.marking)
    }

    /// Schedules the notifications of the days ahead in place of the pending ones, or drops those when the
    /// setting is off. Fixtures never notify.
    internal func refreshNotifications(isOn: Bool, lead: TimeInterval) async {
        guard let store, showsRealData else {
            return
        }
        let now = Date.now
        guard isOn, let end = Calendar.current.date(byAdding: .day, value: NotificationPlan.horizonDays, to: now) else {
            LocalNotifications.shared.replace(with: [])
            return
        }
        let sources = await store.notificationSources(from: now, to: end)
        // A newer refresh has started, with newer mutes.
        guard !Task.isCancelled else {
            return
        }
        LocalNotifications.shared.replace(
            with: NotificationPlan.make(from: sources, state: saved, lead: lead, now: now)
        )
    }
}

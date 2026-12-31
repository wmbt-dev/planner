import NotificationStore
import PlannerCore
import SwiftUI

/// The settings pane for Planner's own notifications: the master switch, the default alert of an event that has
/// none, and a switch per calendar and reminder list; one that is off is muted.
internal struct NotificationsPane: View {
    internal let model: DayModel

    @AppStorage(NotificationPlan.enabledKey)
    private var isOn = false
    @AppStorage(NotificationPlan.leadKey)
    private var lead = NotificationPlan.defaultLead
    /// The user turned them on here and refused them in the system's prompt or settings.
    @State private var isRefused = false

    /// The calendars and lists that are not muted.
    private var notified: Binding<Set<String>> {
        let all = Set(model.calendars.map(\.id))
        return Binding {
            all.subtracting(model.mutes.calendarIDs)
        } set: { notified in
            // A muted calendar that is not on this device just now stays muted.
            model.updateMutes { $0.calendarIDs = $0.calendarIDs.subtracting(all).union(all.subtracting(notified)) }
        }
    }

    internal var body: some View {
        Form {
            Section {
                Toggle("Notifications", isOn: $isOn)
                if isOn, isRefused {
                    Label(
                        "Notifications are not allowed for Planner. Allow them in the system's settings.",
                        systemImage: "exclamationmark.triangle"
                    )
                }
                Picker("Events Without an Alert", selection: $lead) {
                    ForEach(EntryAlert.offsets, id: \.self) { seconds in
                        Text(AlertRows.title(before: seconds)).tag(seconds)
                    }
                }
            } footer: {
                Text("""
                    Planner notifies you of an event at its alerts, and of a reminder when it is due. \
                    Calendar and Reminders notify too: turn their notifications off in the system's settings \
                    to avoid getting each one twice.
                    """)
            }
            #if os(macOS)
            Section {
                LoginItemToggle()
            } footer: {
                Text("Planner keeps running after its window is closed: its notifications and Dock icon stay current.")
            }
            #endif
            CalendarToggles(calendars: model.calendars, titlePrefix: "Notify for ", selection: notified)
        }
        .formStyle(.grouped)
        .navigationTitle("Notifications")
        // Fixtures never notify.
        .disabled(!model.showsRealData)
        .task(id: isOn) {
            isRefused = isOn ? !(await LocalNotifications.shared.allow()) : false
        }
    }
}

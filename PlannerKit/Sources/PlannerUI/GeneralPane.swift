#if os(macOS)
import ServiceManagement
import SwiftUI

/// The General settings pane, on the Mac only: whether Planner runs on with no window, whether its menu bar
/// item is shown, and the switch that has the Mac open it at login. The system keeps the answer to the last,
/// and it is off until asked.
internal struct GeneralPane: View {
    @AppStorage(PlannerAppDelegate.keepsRunningKey)
    private var keepsRunning = true
    @AppStorage(PlannerAppDelegate.showsMenuBarKey)
    private var showsMenuBar = true
    @AppStorage(PlannerAppDelegate.menuBarWombatKey)
    private var iconIsWombat = false
    @State private var opensAtLogin = SMAppService.mainApp.status == .enabled

    private var loginItem: Binding<Bool> {
        Binding {
            opensAtLogin
        } set: { wanted in
            // A refusal leaves the status as it was, and the switch shows the status.
            if wanted {
                try? SMAppService.mainApp.register()
            } else {
                try? SMAppService.mainApp.unregister()
            }
            opensAtLogin = SMAppService.mainApp.status == .enabled
        }
    }

    internal var body: some View {
        Form {
            Section {
                Toggle("Keep Running in the Background", isOn: $keepsRunning)
            } footer: {
                Text("""
                    Planner stays open after its last window is closed, and Quit leaves it in the menu bar: \
                    its notifications stay current. To quit it there, choose Quit Planner in its menu bar item. \
                    Turned off, it quits with its last window.
                    """)
            }
            Section {
                Toggle("Show in Menu Bar", isOn: $showsMenuBar)
                Picker("Menu Bar Icon", selection: $iconIsWombat) {
                    Text("Calendar").tag(false)
                    Text("Wombat").tag(true)
                }
                .disabled(!showsMenuBar)
            } footer: {
                Text("Without the menu bar item Quit really quits Planner, and it opens with a window at login.")
            }
            Section {
                Toggle("Open Planner at Login", isOn: loginItem)
            }
        }
        .formStyle(.grouped)
    }
}
#endif

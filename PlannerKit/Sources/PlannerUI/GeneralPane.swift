#if os(macOS)
import ServiceManagement
import SwiftUI

/// The General settings pane, on the Mac only: the switch that has the Mac open Planner at login. The system
/// keeps the answer, and it is off until asked.
internal struct GeneralPane: View {
    @State private var opensAtLogin = SMAppService.mainApp.status == .enabled

    internal var body: some View {
        Form {
            Section {
                Toggle(
                    "Open Planner at Login",
                    isOn: Binding {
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
                )
            } footer: {
                Text("Planner keeps running after its window is closed: its notifications and Dock icon stay current.")
            }
        }
        .formStyle(.grouped)
    }
}
#endif

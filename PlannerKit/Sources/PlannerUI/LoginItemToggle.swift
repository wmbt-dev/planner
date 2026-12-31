#if os(macOS)
import ServiceManagement
import SwiftUI

/// The switch that has the Mac open Planner at login. The system keeps the answer, and it is off until asked.
internal struct LoginItemToggle: View {
    @State private var isOn = SMAppService.mainApp.status == .enabled

    internal var body: some View {
        Toggle(
            "Open Planner at Login",
            isOn: Binding {
                isOn
            } set: { wanted in
                // A refusal leaves the status as it was, and the switch shows the status.
                if wanted {
                    try? SMAppService.mainApp.register()
                } else {
                    try? SMAppService.mainApp.unregister()
                }
                isOn = SMAppService.mainApp.status == .enabled
            }
        )
    }
}
#endif

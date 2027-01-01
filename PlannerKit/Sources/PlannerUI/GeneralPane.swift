#if os(macOS)
import PlannerCore
import ServiceManagement
import SwiftUI

/// The General settings pane, on the Mac only: when Planner is in the menu bar, which also says what Quit does,
/// and the switch that has the Mac open it at login. The system keeps the answer to the last, and it is off
/// until asked.
internal struct GeneralPane: View {
    @AppStorage(MenuBarPresence.defaultsKey)
    private var presence = MenuBarPresence.always
    @State private var opensAtLogin = SMAppService.mainApp.status == .enabled

    /// What the picked option does, in a line or two.
    private var caption: LocalizedStringKey {
        switch presence {
        case .always:
            """
            Planner is always in the menu bar. Quit leaves it running there, with its notifications kept current; \
            to quit it, choose Quit Planner in its menu bar item.
            """

        case .inBackground:
            """
            Planner is in the menu bar only while it runs without its Dock icon: after Quit, or opened at login. \
            To quit it, choose Quit Planner in its menu bar item.
            """

        case .never:
            "Planner is not in the menu bar. Quit quits it, and at login it opens with its window."
        }
    }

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
                Picker("Show in Menu Bar", selection: $presence) {
                    Text("Always").tag(MenuBarPresence.always)
                    Text("In the Background").tag(MenuBarPresence.inBackground)
                    Text("Never").tag(MenuBarPresence.never)
                }
            } footer: {
                Text(caption)
            }
            Section {
                Toggle("Open Planner at Login", isOn: loginItem)
            }
        }
        .formStyle(.grouped)
    }
}
#endif

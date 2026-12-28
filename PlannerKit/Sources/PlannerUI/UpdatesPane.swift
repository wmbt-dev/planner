import AppUpdates
import SwiftUI

/// The settings pane of a Mac build that updates itself: its version, the automatic check and a check now.
internal struct UpdatesPane: View {
    internal let updater: AppUpdater

    @State private var checksAutomatically = false

    private var version: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? ""
    }

    internal var body: some View {
        Form {
            Section {
                LabeledContent("Installed version", value: version)
                Toggle("Check for updates automatically", isOn: $checksAutomatically)
                Button("Check for Updates…") { updater.check() }
            } footer: {
                Text("""
                    Looks for a new version every six hours while the app runs. \
                    An update is installed only when you choose to.
                    """)
            }
        }
        .formStyle(.grouped)
        .onAppear { checksAutomatically = updater.checksAutomatically }
        .onChange(of: checksAutomatically) { updater.checksAutomatically = checksAutomatically }
    }
}

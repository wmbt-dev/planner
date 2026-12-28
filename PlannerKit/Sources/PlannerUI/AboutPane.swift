import SwiftUI

/// The settings pane that says which app this is: its name, version, build and when it was built, to tell one
/// install from another.
internal struct AboutPane: View {
    // shortcut: the date the app's program file was last written, which is when it was built; stamp the build
    // itself into the Info.plist if a store install ever shows another date.
    private static var built: Date? {
        try? Bundle.main.executableURL?.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate
    }

    @State private var showsWhatsNew = false

    internal var body: some View {
        Form {
            LabeledContent("App", value: Self.info("CFBundleDisplayName") ?? Self.info("CFBundleName") ?? "Planner")
            LabeledContent("Version", value: Self.info("CFBundleShortVersionString") ?? "Unknown")
            LabeledContent("Build", value: Self.info("CFBundleVersion") ?? "Unknown")
            LabeledContent("Built", value: Self.built?.formatted(date: .abbreviated, time: .shortened) ?? "Unknown")
            LabeledContent("Identifier", value: Bundle.main.bundleIdentifier ?? "Unknown")
            if !WhatsNewView.notes.releases.isEmpty {
                Button("What's New") { showsWhatsNew = true }
            }
        }
        .formStyle(.grouped)
        .textSelection(.enabled)
        .navigationTitle("About")
        .sheet(isPresented: $showsWhatsNew) { WhatsNewView() }
    }

    private static func info(_ key: String) -> String? {
        Bundle.main.object(forInfoDictionaryKey: key) as? String
    }
}

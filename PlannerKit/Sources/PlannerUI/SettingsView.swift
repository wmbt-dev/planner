import AppUpdates
import SwiftUI

/// The app's settings: a tab per pane in the Mac settings window, a list of panes in a sheet elsewhere.
public struct SettingsView: View {
    #if os(macOS)
    private static let width = 640.0
    private static let minHeight = 640.0
    #else
    @Environment(\.dismiss)
    private var dismiss
    #endif

    private let model: DayModel
    private let mirroring: MirrorActions?

    public var body: some View {
        #if os(macOS)
        TabView {
            // A new pane is one more Tab here, and one more link in the list below.
            // Mac only: on iPhone and iPad it would be empty.
            Tab("General", systemImage: "gearshape") { GeneralPane() }
            Tab("Calendar Sets", systemImage: "square.stack") { CalendarSetsPane(model: model) }
            Tab("Shortcuts", systemImage: "keyboard") { ShortcutSettingsView() }
            Tab("Appearance", systemImage: "paintbrush") { AppearancePane() }
            Tab("AI", systemImage: "sparkles") { AISettingsPane(model: model) }
            Tab("Notifications", systemImage: "bell") { NotificationsPane(model: model) }
            // Mac only: the engine runs on the Mac, so the other devices have no pane.
            Tab("Mirroring", systemImage: "arrow.triangle.2.circlepath") {
                MirroringPane(model: model, actions: mirroring ?? model.mirrorActions)
            }
            // Only in the build that updates itself; see docs/updates.md.
            if let updater = AppUpdater.shared {
                Tab("Updates", systemImage: "arrow.down.circle") { UpdatesPane(updater: updater) }
            }
            Tab("About", systemImage: "info.circle") { AboutPane() }
        }
        .frame(width: Self.width)
        .frame(minHeight: Self.minHeight)
        #else
        NavigationStack {
            List {
                NavigationLink {
                    CalendarSetsPane(model: model)
                } label: {
                    Label("Calendar Sets", systemImage: "square.stack")
                }
                // An iPhone has no keyboard to press them on.
                if !Device.isPhone {
                    NavigationLink { ShortcutSettingsView() } label: { Label("Shortcuts", systemImage: "keyboard") }
                }
                NavigationLink {
                    AppearancePane()
                } label: {
                    Label("Appearance", systemImage: "paintbrush")
                }
                NavigationLink { AISettingsPane(model: model) } label: { Label("AI", systemImage: "sparkles") }
                NavigationLink {
                    NotificationsPane(model: model)
                } label: {
                    Label("Notifications", systemImage: "bell")
                }
                NavigationLink { AboutPane() } label: { Label("About", systemImage: "info.circle") }
            }
            .navigationTitle("Settings")
            .toolbarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
        #endif
    }

    /// Settings of `model`. Pass the model the planner window shows, so a change appears there at once.
    /// `mirroring` is the engine for the Mirroring pane of the Mac; without it the pane only edits rules.
    public init(model: DayModel, mirroring: MirrorActions? = nil) {
        self.model = model
        self.mirroring = mirroring
    }
}

#Preview {
    SettingsView(model: DayModel())
}

import AppUpdates
import PlannerCore
import SwiftUI

/// The planner's menu bar commands, with the shortcuts the user set. Add to the app's window group.
public struct PlannerCommands: Commands {
    /// The id the app gives its window group, so that New Window can open another one.
    public static let windowID = "planner"

    @AppStorage(ShortcutMap.defaultsKey)
    private var stored = Data()
    @FocusedValue(\.performCommand)
    private var perform
    @FocusedValue(\.recordingShortcut)
    private var recording
    @Environment(\.openWindow)
    private var openWindow

    public var body: some Commands {
        // Only in the build that updates itself; reading the updater here also starts it with the app.
        CommandGroup(after: .appInfo) {
            if let updater = AppUpdater.shared {
                Button("Check for Updates…") { updater.check() }
            }
        }
        // New Event takes Command-N, as in Calendar, so New Window is stated here with another shortcut.
        CommandGroup(replacing: .newItem) {
            button(.newEvent)
            button(.newReminder)
            Button("New Window") { openWindow(id: Self.windowID) }
                .keyboardShortcut("n", modifiers: [.command, .shift])
        }
        CommandGroup(after: .textEditing) { button(.search) }
        CommandGroup(replacing: .sidebar) {
            button(.commandPalette)
            button(.commandPaletteAlternate)
            Divider()
            button(.toggleSidebar)
            Divider()
            button(.today)
            button(.previousDay)
            button(.nextDay)
            Divider()
            ForEach(ShortcutCommand.viewCommands, id: \.self) { button($0) }
            Divider()
            button(.zoomIn)
            button(.zoomOut)
            Divider()
            button(.viewReminders)
            Divider()
            button(.refresh)
        }
    }

    /// Creates the commands.
    public init() {
        // Nothing to set up.
    }

    private func button(_ command: ShortcutCommand) -> some View {
        Button(command.title) { perform?(command) }
            // No shortcut while the settings record one, so the keys reach the recorder.
            .keyboardShortcut(recording != nil ? nil : KeyboardShortcut(ShortcutMap(data: stored)[command]))
            .disabled(perform == nil)
    }
}

extension KeyboardShortcut {
    internal init?(_ shortcut: Shortcut) {
        guard let key = shortcut.key.first else {
            return nil
        }
        self.init(KeyEquivalent(key), modifiers: Shortcut.Modifiers.pairs.reduce(into: []) { result, pair in
            if shortcut.modifiers.contains(pair.0) {
                result.insert(pair.1)
            }
        })
    }
}

extension Shortcut.Modifiers {
    internal static let pairs: [(Self, EventModifiers)] = [
        (.control, .control), (.option, .option), (.shift, .shift), (.command, .command),
    ]

    internal init(_ modifiers: EventModifiers) {
        self = Self.pairs.reduce(into: []) { result, pair in
            if modifiers.contains(pair.1) {
                result.insert(pair.0)
            }
        }
    }
}

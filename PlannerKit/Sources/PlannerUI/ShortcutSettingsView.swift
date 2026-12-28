import PlannerCore
import SwiftUI

/// Settings pane: every command with its keyboard shortcut, which the user can record anew or reset.
public struct ShortcutSettingsView: View {
    @AppStorage(ShortcutMap.defaultsKey)
    private var stored = Data()
    /// The command whose shortcut has the focus; it takes the next shortcut the user presses.
    @FocusState private var recording: ShortcutCommand?

    private var map: ShortcutMap {
        ShortcutMap(data: stored)
    }

    public var body: some View {
        Form {
            Section {
                ForEach(ShortcutCommand.allCases, id: \.self, content: row)
            } footer: {
                Text("Choose a shortcut, then press the new keys with Command or Control. Escape cancels.")
            }
            Button("Restore Defaults") { stored = Data() }
                .disabled(map == ShortcutMap())
        }
        .formStyle(.grouped)
        .focusedSceneValue(\.recordingShortcut, recording)
    }

    /// Creates the pane.
    public init() {
        // Nothing to set up.
    }

    private func row(_ command: ShortcutCommand) -> some View {
        LabeledContent {
            if map[command] != command.defaultShortcut {
                Button("Reset \(command.title)", systemImage: "arrow.uturn.backward") {
                    set(command.defaultShortcut, for: command)
                }
                .labelStyle(.iconOnly)
                .buttonStyle(.borderless)
            }
            // Focus is the recording state, so a click elsewhere or Tab ends it.
            Text(recording == command ? "Press shortcut…" : map[command].label)
                .focusable()
                .focused($recording, equals: command)
                .onKeyPress(phases: .down) { record($0, for: command) }
                .onTapGesture { recording = command }
                .accessibilityAddTraits(.isButton)
                .accessibilityHint("Records a new shortcut")
        } label: {
            Text(command.title)
            if let warning = warning(for: command) {
                Label(warning, systemImage: "exclamationmark.triangle")
            }
        }
    }

    private func warning(for command: ShortcutCommand) -> String? {
        let others = map.conflicts(with: command).map(\.title)
        if !others.isEmpty {
            return "Also the shortcut of \(others.formatted(.list(type: .and)))"
        }
        return Shortcut.system.contains(map[command]) ? "The system uses this shortcut" : nil
    }

    private func record(_ press: KeyPress, for command: ShortcutCommand) -> KeyPress.Result {
        if press.key == .escape {
            recording = nil
            return .handled
        }
        let shortcut = Shortcut(String(press.key.character), Shortcut.Modifiers(press.modifiers))
        // Tab and plain typing stay with the system.
        guard shortcut.isRecordable else {
            return .ignored
        }
        set(shortcut, for: command)
        recording = nil
        return .handled
    }

    private func set(_ shortcut: Shortcut, for command: ShortcutCommand) {
        var changed = map
        changed[command] = shortcut
        stored = changed.data
    }
}

#Preview {
    ShortcutSettingsView()
}

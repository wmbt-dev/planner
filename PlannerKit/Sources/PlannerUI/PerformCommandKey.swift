import PlannerCore
import SwiftUI

/// Runs a command in the window that has the focus; `PlannerRootView` sets it, `PlannerCommands` calls it.
internal struct PerformCommandKey: FocusedValueKey {
    internal typealias Value = @MainActor (ShortcutCommand) -> Void
}

extension FocusedValues {
    internal var performCommand: PerformCommandKey.Value? {
        get { self[PerformCommandKey.self] }
        set { self[PerformCommandKey.self] = newValue }
    }
    /// The command the shortcut settings record a new shortcut for.
    @Entry internal var recordingShortcut: ShortcutCommand?
}

import AIClient
import Combine
import PlannerCore
import SwiftUI

/// Keeps the settings the same on the user's devices, through the key-value store of iCloud. Without
/// the iCloud key-value capability on the app the store stays on the device, and nothing else changes.
internal struct SettingsSync: ViewModifier {
    /// The settings that sync, by their key in the defaults.
    private static let keys = [
        ExtraTimeZone.defaultsKey, ExtraTimeZone.pickedKey,
        TravelEstimate.isOnKey, SavedPlace.defaultsKey, SavedPlace.startKey, TravelMode.defaultsKey,
        TravelPlan.earlyKey, TravelPlan.defaultsKey,
        WombatStyle.defaultsKey, WombatThought.defaultsKey, WombatThinking.looksLeftKey,
        ViewSwitcherStyle.defaultsKey, ShortcutMap.defaultsKey, TimelineStrip.rowsKey, ReminderSort.defaultsKey,
        DayForecast.defaultsKey, SummaryPrompt.briefDefaultsKey, TextEntryPrompt.defaultsKey,
        ClaudeModel.defaultsKey, DayModel.showsCompletedKey, DayHours.startKey, DayHours.endKey,
        // The hidden and the muted events, which their accounts name alike on every device.
        SyncedMarks.defaultsKey,
        // Not what belongs to one device: its layout, the view it is in, and whatever names a calendar or a
        // list, which has another identifier on each device.
    ]

    internal let model: DayModel
    @AppStorage(SyncedMarks.defaultsKey)
    private var marks: Data?

    /// Takes what iCloud has that differs from the defaults.
    private static func pull() {
        for key in keys {
            let theirs = NSUbiquitousKeyValueStore.default.object(forKey: key) as? NSObject
            if let theirs, theirs != UserDefaults.standard.object(forKey: key) as? NSObject {
                UserDefaults.standard.set(theirs, forKey: key)
            }
        }
    }

    /// Gives iCloud what the defaults have that differs from it.
    private static func push() {
        for key in keys {
            let ours = UserDefaults.standard.object(forKey: key) as? NSObject
            if let ours, ours != NSUbiquitousKeyValueStore.default.object(forKey: key) as? NSObject {
                NSUbiquitousKeyValueStore.default.set(ours, forKey: key)
            }
        }
    }

    internal func body(content: Content) -> some View {
        let center = NotificationCenter.default
        content
            .onReceive(
                center.publisher(for: NSUbiquitousKeyValueStore.didChangeExternallyNotification)
                    .receive(on: RunLoop.main)
            ) { _ in Self.pull() }
            .onReceive(center.publisher(for: UserDefaults.didChangeNotification).receive(on: RunLoop.main)) { _ in
                Self.push()
            }
            .onChange(of: marks, initial: true) { model.takeSyncedMarks() }
            .task {
                // What iCloud has wins on a start; what only this device has goes up.
                NSUbiquitousKeyValueStore.default.synchronize()
                Self.pull()
                Self.push()
            }
    }
}

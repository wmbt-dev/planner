#if os(macOS)
import AppKit

/// The Mac app's delegate: decides whether Planner runs on after its last window is closed.
@preconcurrency
@MainActor
public final class PlannerAppDelegate: NSObject, NSApplicationDelegate {
    /// Whether the app keeps running with no window, in the defaults; on until the user turns it off.
    /// Not synced: it belongs to one Mac.
    internal static let keepsRunningKey = "keepsRunningInBackground"

    /// Quits with the last window when the user turned Keep Running in the Background off.
    public func applicationShouldTerminateAfterLastWindowClosed(_: NSApplication) -> Bool {
        !(UserDefaults.standard.object(forKey: Self.keepsRunningKey) as? Bool ?? true)
    }

    deinit {
        // Nothing to release; SwiftLint's required_deinit wants it stated.
    }
}
#endif

#if os(macOS)
import AppKit
import AppUpdates

/// The Mac app's delegate: decides whether Planner runs on after its last window is closed and after Quit,
/// and moves it between the Dock and the menu bar.
@preconcurrency
@MainActor
public final class PlannerAppDelegate: NSObject, NSApplicationDelegate {
    /// Whether the app keeps running with no window, in the defaults; on until the user turns it off.
    /// Not synced: it belongs to one Mac.
    internal static let keepsRunningKey = "keepsRunningInBackground"
    /// Whether the menu bar item is shown, in the defaults; on until the user hides it. Not synced either.
    internal static let showsMenuBarKey = "showsMenuBarItem"
    /// Whether the menu bar item's icon is the wombat, in the defaults; the calendar until the user picks it.
    internal static let menuBarWombatKey = "menuBarIconIsWombat"
    /// The reason a quit event carries when the system logs out, restarts or shuts down: "why?".
    private static let quitReason: AEKeyword = 0x7768_793F
    /// What the launch event carries when the system opened the app at login: "prdt" and "lgit".
    private static let launchData: AEKeyword = 0x7072_6474
    private static let loginItem: OSType = 0x6C67_6974

    /// Quit Planner in the menu bar item was chosen: the app really quits.
    private static var isQuitting = false

    private static var keepsRunning: Bool {
        UserDefaults.standard.object(forKey: keepsRunningKey) as? Bool ?? true
    }

    /// Whether the app may run with the menu bar item alone. Never with the item hidden: it would be invisible.
    private static var staysInMenuBar: Bool {
        keepsRunning && UserDefaults.standard.object(forKey: showsMenuBarKey) as? Bool ?? true
    }

    /// The windows of the app the user can see: not the menu bar item's own.
    internal static var windows: [NSWindow] {
        NSApplication.shared.windows.filter { $0.canBecomeMain && ($0.isVisible || $0.isMiniaturized) }
    }

    /// Brings the Dock icon back and the app to the front. Answers whether a planner window came with it;
    /// without one the caller opens one.
    @discardableResult
    internal static func showInDock() -> Bool {
        NSApplication.shared.setActivationPolicy(.regular)
        NSApplication.shared.activate()
        let planner = windows.first { $0.identifier?.rawValue.hasPrefix(PlannerCommands.windowID) == true }
        planner?.makeKeyAndOrderFront(nil)
        return planner != nil
    }

    /// Quits for good, whatever the setting says.
    internal static func quit() {
        isQuitting = true
        NSApplication.shared.terminate(nil)
    }

    /// Closes the windows and leaves only the menu bar item: no Dock icon, and the app runs on.
    private static func hide() {
        windows.forEach { $0.close() }
        NSApplication.shared.setActivationPolicy(.accessory)
    }

    /// Opened at login with the setting on, the app starts in the menu bar with no window; with the menu bar
    /// item hidden it shows its window.
    public func applicationDidFinishLaunching(_: Notification) {
        let launch = NSAppleEventManager.shared().currentAppleEvent
        if Self.staysInMenuBar, launch?.paramDescriptor(forKeyword: Self.launchData)?.enumCodeValue == Self.loginItem {
            // After this turn of the run loop, when the window the system restores or opens is there to close.
            DispatchQueue.main.async { Self.hide() }
        }
    }

    /// Quits with the last window when the user turned Keep Running in the Background off.
    public func applicationShouldTerminateAfterLastWindowClosed(_: NSApplication) -> Bool {
        !Self.keepsRunning
    }

    /// With the setting on, Quit leaves the app in the menu bar. It really quits with the menu bar item hidden,
    /// from the item, for an update, and when the system logs out, restarts or shuts down.
    public func applicationShouldTerminate(_: NSApplication) -> NSApplication.TerminateReply {
        let bySystem = NSAppleEventManager.shared().currentAppleEvent?
            .attributeDescriptor(forKeyword: Self.quitReason) != nil
        guard Self.staysInMenuBar, !Self.isQuitting, !AppUpdater.isRelaunching, !bySystem else {
            return .terminateNow
        }
        Self.hide()
        return .terminateCancel
    }

    /// The app was opened again while it was in the menu bar only: back to the Dock, and the system opens a window.
    public func applicationShouldHandleReopen(_: NSApplication, hasVisibleWindows _: Bool) -> Bool {
        NSApplication.shared.setActivationPolicy(.regular)
        return true
    }

    deinit {
        // Nothing to release; SwiftLint's required_deinit wants it stated.
    }
}
#endif

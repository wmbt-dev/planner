#if os(macOS)
import AppKit
import AppUpdates
import PlannerCore

/// The Mac app's delegate: decides whether Planner runs on after Quit, and moves it between the Dock and the
/// menu bar. Closing the last window never quits it.
@preconcurrency
@MainActor
public final class PlannerAppDelegate: NSObject, NSApplicationDelegate {
    /// Whether the menu bar item's icon is the wombat, in the defaults; the calendar until the user picks it.
    internal static let menuBarWombatKey = "menuBarIconIsWombat"
    /// The reason a quit event carries when the system logs out, restarts or shuts down: "why?".
    private static let quitReason: AEKeyword = 0x7768_793F
    /// What the launch event carries when the system opened the app at login: "prdt" and "lgit".
    private static let launchData: AEKeyword = 0x7072_6474
    private static let loginItem: OSType = 0x6C67_6974

    /// Quit Planner in the menu bar item was chosen: the app really quits.
    private static var isQuitting = false

    /// Whether the app may run with the menu bar item alone. Never without the item: it would be invisible.
    private static var staysInMenuBar: Bool {
        MenuBarPresence(in: .standard).keepsRunningAfterQuit
    }

    /// The windows of the app the user can see: not the menu bar item's own.
    internal static var windows: [NSWindow] {
        NSApplication.shared.windows.filter { $0.canBecomeMain && ($0.isVisible || $0.isMiniaturized) }
    }

    /// Brings the Dock icon back and, when a planner window is open, the app and that window to the front: the
    /// one on this desktop if there is one, else one on another desktop, minimised or full screen, which stays
    /// where it is and the system goes to. Answers `false` without a planner window, and does not activate the
    /// app then: the caller opens a window first, so that it opens on the desktop the user is on, and then
    /// calls `comeToFront`.
    @discardableResult
    internal static func showInDock() -> Bool {
        setDockIcon(true)
        guard windows.contains(where: isPlanner) else {
            return false
        }
        comeToFront(settings: false)
        return true
    }

    /// Puts the app in front of the other apps, with a planner window in front and key, or with `settings` the
    /// Settings window: the one on this desktop if there is one.
    internal static func comeToFront(settings: Bool) {
        // On the next turn of the run loop: a Dock icon just given back has to take effect first, and a window
        // just asked for has to be there.
        DispatchQueue.main.async {
            // Not the cooperative `activate()`: the system may decline it for an app that was in the menu bar
            // only, and the window then opens behind the app the user was in.
            NSApplication.shared.activate(ignoringOtherApps: true)
            let wanted = windows.filter { isPlanner($0) != settings }
            let window = wanted.first(where: \.isOnActiveSpace) ?? wanted.first
            // Also takes it out of the Dock when it is minimised.
            window?.makeKeyAndOrderFront(nil)
            // In front even if the system did not make the app active.
            window?.orderFrontRegardless()
        }
    }

    /// Whether `window` shows the planner: SwiftUI names each window of a group after the group's id. Not a view
    /// in the window that reports it: one behind the planner's root view broke the agenda's paging.
    private static func isPlanner(_ window: NSWindow) -> Bool {
        window.identifier?.rawValue.hasPrefix(PlannerCommands.windowID) == true
    }

    /// Quits for good, whatever the setting says.
    internal static func quit() {
        isQuitting = true
        NSApplication.shared.terminate(nil)
    }

    /// Closes the windows and leaves only the menu bar item: no Dock icon, and the app runs on.
    private static func hide() {
        windows.forEach { $0.close() }
        setDockIcon(false)
    }

    /// Gives the app its Dock icon or takes it away, and tells the menu bar item, which may show only without.
    private static func setDockIcon(_ isShown: Bool) {
        NSApplication.shared.setActivationPolicy(isShown ? .regular : .accessory)
        MenuBarToday.shared.hasDockIcon = isShown
    }

    /// Opened at login, the app starts in the menu bar with no window; with no menu bar item it shows its window.
    public func applicationDidFinishLaunching(_: Notification) {
        let launch = NSAppleEventManager.shared().currentAppleEvent
        if Self.staysInMenuBar, launch?.paramDescriptor(forKeyword: Self.launchData)?.enumCodeValue == Self.loginItem {
            // After this turn of the run loop, when the window the system restores or opens is there to close.
            DispatchQueue.main.async { Self.hide() }
        }
    }

    /// Quit leaves the app in the menu bar. It really quits with no menu bar item, from the item, for an update,
    /// and when the system logs out, restarts or shuts down.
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
        Self.setDockIcon(true)
        return true
    }

    deinit {
        // Nothing to release; SwiftLint's required_deinit wants it stated.
    }
}
#endif

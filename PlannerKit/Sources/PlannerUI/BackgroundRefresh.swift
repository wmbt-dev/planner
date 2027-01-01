#if os(iOS)
import BackgroundTasks
#endif
import CalendarStore
import Combine
import PlannerCore
import SwiftUI
import WidgetKit

/// Keeps the app current with no window on screen: the Mac app runs on after its last window is closed and, in
/// the menu bar, after Quit; the system wakes the iPhone and iPad app now and then.
@preconcurrency
@MainActor
internal enum BackgroundRefresh {
    private static let reloadDebounce = 0.3
    private static let replanDebounce = 2.0
    private static let hour = 3_600.0
    private static let minute = 60.0
    /// Listed under `BGTaskSchedulerPermittedIdentifiers` in the app's Info.plist.
    internal static let taskID = (Bundle.main.bundleIdentifier ?? "") + ".refresh"

    private static var following: [AnyCancellable] = []
    private static var replanning: Task<Void, Never>?

    /// The database, the date or the time zone changed. A sync posts bursts, hence the debounce.
    private static func changes(debounce seconds: Double) -> some Publisher<Notification, Never> {
        Publishers.MergeMany(
            [EventKitStore.changedNotification, .NSCalendarDayChanged, .NSSystemTimeZoneDidChange]
                .map { NotificationCenter.default.publisher(for: $0) }
        )
        .debounce(for: .seconds(seconds), scheduler: DispatchQueue.main)
    }

    /// From now until the app quits, every change reloads `model` and plans the notifications again, whether a
    /// window shows it or not. On the Mac the Dock icon follows the date too.
    internal static func follow(_ model: DayModel) {
        following = [
            changes(debounce: reloadDebounce).sink { _ in
                model.reload()
                #if os(macOS)
                // A window draws the icon itself, in the appearance the user picked for the app.
                if PlannerAppDelegate.windows.isEmpty {
                    DockDateModifier.show(isDark: NSApplication.shared.effectiveAppearance.name == .darkAqua)
                }
                Task { await MenuBarToday.shared.read(for: model) }
                #endif
            },
            changes(debounce: replanDebounce).sink { _ in replan(model) },
        ]
        #if os(macOS)
        // The menu bar item: today now, and every minute what is over leaves its list.
        Task { await MenuBarToday.shared.read(for: model) }
        following.append(
            Timer.publish(every: minute, on: .main, in: .common).autoconnect().sink { _ in MenuBarToday.shared.tick() }
        )
        #endif
    }

    /// Plans the notifications again with the settings as saved. A plan still being read is dropped, so an older
    /// one never replaces a newer.
    @discardableResult
    internal static func replan(_ model: DayModel) -> Task<Void, Never> {
        replanning?.cancel()
        let defaults = UserDefaults.standard
        let task = Task {
            await model.refreshNotifications(
                isOn: defaults.bool(forKey: NotificationPlan.enabledKey),
                lead: defaults.object(forKey: NotificationPlan.leadKey) as? Double ?? NotificationPlan.defaultLead
            )
        }
        replanning = task
        return task
    }

    /// Asks the system to wake the app in the background, in an hour at the earliest; it decides when.
    internal static func schedule() async {
        #if os(iOS)
        let request = BGAppRefreshTaskRequest(identifier: taskID)
        request.earliestBeginDate = .now + hour
        // Refused in the simulator and when the user turned Background App Refresh off: then nothing wakes the app.
        _ = try? await BGTaskScheduler.shared.submitTaskRequest(request)
        #endif
    }

    /// What the app does when the system wakes it: asks for the next wake, marks the days stale, plans the
    /// notifications again and has the widgets read the day again.
    internal static func run(_ model: DayModel) async {
        await schedule()
        model.reload()
        var plan = replan(model)
        while !Task.isCancelled {
            let current = plan
            // The system ended the wake early: the plan is dropped with it.
            await withTaskCancellationHandler { await current.value } onCancel: { current.cancel() }
            // A change that arrived meanwhile started a newer plan and dropped this one: wait for that one.
            guard let latest = replanning, latest != current else {
                break
            }
            plan = latest
        }
        WidgetCenter.shared.reloadAllTimelines()
    }
}

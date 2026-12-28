import Foundation
import PlannerCore
import UserNotifications

/// The app's local notifications. The only code that imports UserNotifications; what is scheduled is decided
/// in `PlannerCore`, and nothing here reads the calendar.
public final class LocalNotifications: NSObject, UNUserNotificationCenterDelegate, Sendable {
    /// One for the app: the system has one notification centre and one delegate.
    public static let shared = LocalNotifications()
    private static let linkKey = "link"
    private static let momentParts: Set<Calendar.Component> = [.year, .month, .day, .hour, .minute, .second]

    /// The links of the notifications the user tapped, see `DayLink`. Kept until someone reads them, so a tap
    /// that launched the app is not lost.
    public let taps: AsyncStream<URL>
    private let tapped: AsyncStream<URL>.Continuation

    override private init() {
        (taps, tapped) = AsyncStream.makeStream(of: URL.self)
        super.init()
    }

    /// Starts receiving taps. Call it before the app has finished launching, or the tap that launched it is lost.
    public func listen() {
        UNUserNotificationCenter.current().delegate = self
    }

    /// Whether the user allows notifications. Asks the first time; later it only reports the answer.
    public func allow() async -> Bool {
        (try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound])) ?? false
    }

    /// Drops everything pending and schedules `planned` instead. Without the user's permission nothing is shown.
    public func replace(with planned: [PlannedNotification]) {
        let center = UNUserNotificationCenter.current()
        center.removeAllPendingNotificationRequests()
        for item in planned {
            let content = UNMutableNotificationContent()
            content.title = item.title
            content.body = item.start.formatted(date: .abbreviated, time: item.isAllDay ? .omitted : .shortened)
            content.sound = .default
            content.userInfo = [Self.linkKey: item.link?.absoluteString ?? ""]
            let trigger = UNCalendarNotificationTrigger(
                dateMatching: Calendar.current.dateComponents(Self.momentParts, from: item.fire),
                repeats: false
            )
            // Not awaited, so a later replace cannot overtake this one half way.
            center.add(UNNotificationRequest(identifier: item.id, content: content, trigger: trigger))
        }
    }

    /// The user tapped a notification.
    ///
    /// SwiftLint passes neither form of the two delegate methods as they would be written: the one with a
    /// completion handler has an `@escaping` that nothing needs, the async one has nothing to await. They are
    /// async and answer on the main actor, where the system calls the other form.
    public func userNotificationCenter(_: UNUserNotificationCenter, didReceive response: UNNotificationResponse) async {
        let link = response.notification.request.content.userInfo[Self.linkKey] as? String
        if let url = link.flatMap(URL.init(string:)) {
            _ = await MainActor.run { tapped.yield(url) }
        }
    }

    /// A notification is due while the app is in front: it shows all the same.
    public func userNotificationCenter(
        _: UNUserNotificationCenter,
        willPresent _: UNNotification
    ) async -> UNNotificationPresentationOptions {
        await MainActor.run { [.banner, .list, .sound] }
    }

    deinit {
        // Nothing to release; SwiftLint's required_deinit wants it stated.
    }
}

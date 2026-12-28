#if canImport(EventKitUI)
import EventKit
import EventKitUI
import PlannerCore

/// The system's own view of an event, in a navigation controller, to present as a sheet.
///
/// EventKit has no call that answers an invitation; this view is the only public way on iPhone and iPad: for an
/// invitation it shows the system's Accept, Maybe and Decline buttons, and the system sends the answer.
/// The Mac has no such view, see `EventKitStore.calendarAppURL(of:)`.
@preconcurrency
@MainActor
public final class SystemEventView: UINavigationController, @MainActor EKEventViewDelegate {
    // shortcut: a second event store, on the main actor, because the view needs an `EKEvent` and none may leave
    // `EventKitStore`; pass the store's own if two of them ever disagree.
    private static let store = EKEventStore()

    private var onClose: () -> Void = {
        // Set by `init(showing:onClose:)`.
    }

    /// The view of the event behind `entry`, or `nil` when the calendar no longer has it.
    /// `onClose` is called when the user has answered, deleted the event or pressed Done.
    public convenience init?(showing entry: TimelineEntry, onClose: @escaping () -> Void) {
        guard let event = try? EventKitStore.occurrence(of: entry, in: Self.store) else {
            return nil
        }
        let viewer = EKEventViewController()
        viewer.event = event
        viewer.allowsCalendarPreview = true
        self.init(rootViewController: viewer)
        self.onClose = onClose
        viewer.delegate = self
    }

    /// Closes the view after any action: the planner reloads when the calendar changes.
    public func eventViewController(_: EKEventViewController, didCompleteWith _: EKEventViewAction) {
        onClose()
    }

    deinit {
        // Nothing to release; SwiftLint's required_deinit wants it stated.
    }
}
#endif

#if os(iOS)
import CalendarStore
import PlannerCore
import SwiftUI

/// The system's view of an event, where an invitation is answered; see `SystemEventView`.
internal struct SystemEventSheet: UIViewControllerRepresentable {
    internal let entry: TimelineEntry
    @Environment(\.dismiss)
    private var dismiss

    internal func makeUIViewController(context _: Context) -> UIViewController {
        let close = dismiss
        return SystemEventView(showing: entry) { close() } ?? UIHostingController(
            rootView: ContentUnavailableView(
                "The calendar no longer has this event.",
                systemImage: "calendar.badge.exclamationmark"
            )
        )
    }

    internal func updateUIViewController(_: UIViewController, context _: Context) {
        // Nothing to update: the system's view follows the event by itself.
    }
}
#endif

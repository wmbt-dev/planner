import AppIntents
import SwiftUI
#if os(macOS)
import AppKit

private let becameActive = NSApplication.didBecomeActiveNotification
#else
import UIKit

private let becameActive = UIApplication.didBecomeActiveNotification
#endif

/// Shows the calendar set of the Focus that is on. The system's call of the filter is not relied on alone:
/// it is reported not to come on the Mac, so the filter is also read on a start and on every return to the app.
internal struct FocusFilterSync: ViewModifier {
    internal let model: DayModel

    internal func body(content: Content) -> some View {
        let center = NotificationCenter.default
        content
            .onReceive(center.publisher(for: ShowCalendarSetFilter.performed).receive(on: RunLoop.main)) { note in
                model.applyFocusFilter(note.object as? String)
            }
            .onReceive(center.publisher(for: becameActive)) { _ in
                Task { await readCurrent() }
            }
            .task { await readCurrent() }
    }

    private func readCurrent() async {
        // A read that fails says nothing about the Focus, so the set stays as it is.
        if let filter = try? await ShowCalendarSetFilter.current {
            model.applyFocusFilter(filter.calendarSet?.id)
        }
    }
}

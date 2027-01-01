#if os(macOS)
import AppKit
import SwiftUI

/// Tells the app which of its windows show the planner, so that Open Planner in the menu bar item finds one for
/// certain, on any desktop. Put it behind the planner's root view.
internal struct PlannerWindowMark: NSViewRepresentable {
    /// A view that reports the window it lands in.
    internal final class Marker: NSView {
        override internal func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            if let window {
                PlannerAppDelegate.plannerWindows.add(window)
            }
        }

        deinit {
            // Nothing to release; SwiftLint's required_deinit wants it stated.
        }
    }

    internal func makeNSView(context _: Context) -> Marker {
        Marker()
    }

    internal func updateNSView(_: Marker, context _: Context) {
        // Nothing to update.
    }
}
#endif

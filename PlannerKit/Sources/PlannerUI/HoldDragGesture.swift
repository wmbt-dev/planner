#if !os(macOS)
import SwiftUI
import UIKit

/// A long press that goes on as a drag, for marking a span of the timeline by touch. A recogniser of UIKit:
/// a SwiftUI gesture on the grid would take the touches of the scroll.
internal struct HoldDragGesture: UIGestureRecognizerRepresentable {
    internal final class Coordinator {
        internal var start = 0.0

        deinit {
            // Nothing to release; SwiftLint's required_deinit wants it stated.
        }
    }

    private static let holdTime = 0.35

    /// Called with the heights of the first touch and of the finger now, while the drag goes on.
    internal let onChange: (Double, Double) -> Void
    /// Called with the same heights when the finger lifts, or with `nil` when the drag was called off.
    internal let onEnd: ((first: Double, last: Double)?) -> Void

    internal func makeCoordinator(converter _: CoordinateSpaceConverter) -> Coordinator {
        Coordinator()
    }

    internal func makeUIGestureRecognizer(context _: Context) -> UILongPressGestureRecognizer {
        let recognizer = UILongPressGestureRecognizer()
        recognizer.minimumPressDuration = Self.holdTime
        return recognizer
    }

    internal func handleUIGestureRecognizerAction(_ recognizer: UILongPressGestureRecognizer, context: Context) {
        let height = context.converter.localLocation.y
        switch recognizer.state {
        case .began:
            context.coordinator.start = height
            onChange(height, height)

        case .changed:
            onChange(context.coordinator.start, height)

        case .ended:
            onEnd((context.coordinator.start, height))

        default:
            onEnd(nil)
        }
    }
}
#endif

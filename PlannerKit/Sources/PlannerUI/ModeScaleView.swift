import PlannerCore
import SwiftUI

/// The view-mode switcher as a scale: a ruler with a mark for each mode and a marker on the current one.
/// A click picks the nearest mode; a drag moves the marker and picks each mode it passes.
internal struct ModeScaleView: View {
    private static let regular = (ticksPerMode: 4, spacing: 5.0)
    /// As wide as the menu the compact toolbar shows for the other look.
    private static let compact = (ticksPerMode: 3, spacing: 4.0)

    @Binding internal var mode: ViewMode
    internal let isCompact: Bool

    /// Where the pointer or finger is while it drags, as a place on the scale.
    @GestureState private var dragPlace: Double?

    private var marks: ModeScaleMarks {
        let look = isCompact ? Self.compact : Self.regular
        let scale = ModeScale(ticksPerMode: look.ticksPerMode)
        return ModeScaleMarks(
            scale: scale,
            spacing: look.spacing,
            marker: dragPlace ?? scale.place(of: mode),
            label: dragPlace == nil ? nil : mode.title
        )
    }

    internal var body: some View {
        let drawing = marks
        let place = { (value: DragGesture.Value) in
            drawing.scale.place(atOffset: value.location.x - ModeScaleMarks.inset, length: drawing.length)
        }
        drawing
            // Follows the drag as it is; slides to the mode's mark on a click, a shortcut or the drag's end.
            .animation(dragPlace == nil ? .snappy : nil, value: drawing.marker)
            .contentShape(.rect)
            .gesture(
                DragGesture(minimumDistance: 0)
                    .updating($dragPlace) { value, dragPlace, _ in dragPlace = place(value) }
                    .onChanged { value in
                        let picked = drawing.scale.mode(at: place(value))
                        if picked != mode {
                            mode = picked
                        }
                    }
            )
            .help(mode.title)
            .accessibilityElement()
            .accessibilityLabel("View")
            .accessibilityValue(mode.title)
            .accessibilityAdjustableAction { direction in
                switch direction {
                case .increment:
                    mode = mode.zoomed(by: 1)

                case .decrement:
                    mode = mode.zoomed(by: -1)

                @unknown default:
                    break
                }
            }
    }
}

import PlannerCore
import SwiftUI

/// The empty grid behind the entry blocks of one day. A click closes the details when they are open; otherwise
/// it starts a new event at the time clicked, which is typed in place (`TimelineDraftArea`). A drag, by touch
/// after a long press, sets the start and the end.
/// Not for VoiceOver or the keyboard, which have the New Event command and the close button.
internal struct TimelineGridClick: View {
    private static let dragStart = 8.0
    /// A click outside the details closes them before it reaches the grid, which must not take it for a click
    /// on an empty grid.
    private static let closingSeconds = 0.4

    internal let content: TimelineContent
    internal let model: DayModel
    internal let drag: TimelineDrag

    @Environment(\.calendar)
    private var calendar
    /// When the details last closed.
    @State private var closed = Date.distantPast

    internal var body: some View {
        Color.clear
            .contentShape(.rect)
            .onTapGesture { spot in
                if model.selectedEntryID != nil {
                    model.selectedEntryID = nil
                } else if drag.draft != nil {
                    drag.draft = nil
                } else if model.newEntry == nil, Date.now.timeIntervalSince(closed) > Self.closingSeconds {
                    // Only the start: the event gets the default length.
                    startNew(at: slots(from: spot.y, to: spot.y).start, until: nil)
                }
            }
            .onChange(of: model.selectedEntryID) { _, selected in
                if selected == nil {
                    closed = .now
                }
            }
            #if os(macOS)
            .gesture(
                DragGesture(minimumDistance: Self.dragStart)
                    .onChanged { preview(from: $0.startLocation.y, to: $0.location.y) }
                    .onEnded { finish(from: $0.startLocation.y, to: $0.location.y) }
            )
            #else
            // By touch a plain drag is the scroll, so the drag starts with a long press.
            .gesture(
                HoldDragGesture(onChange: preview) { span in
                    if let span {
                        finish(from: span.first, to: span.last)
                    } else {
                        drag.show(nil)
                    }
                }
            )
            #endif
            .accessibilityHidden(true)
    }

    private func slots(from first: Double, to second: Double) -> DateInterval {
        content.scale.slots(from: first, to: second, snapMinutes: TimelineDrag.snapMinutes, in: content.day)
    }

    private func preview(from first: Double, to last: Double) {
        drag.show(slots(from: first, to: last), labelsEnd: true)
    }

    private func finish(from first: Double, to last: Double) {
        drag.show(nil)
        let span = slots(from: first, to: last)
        model.selectedEntryID = nil
        startNew(at: span.start, until: span.end)
    }

    private func startNew(at start: Date, until end: Date?) {
        let event = EventDraft(start: start, end: end, calendar: calendar)
        drag.draft = DateInterval(start: event.start, end: event.end)
    }
}

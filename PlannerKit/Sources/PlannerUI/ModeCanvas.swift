import PlannerCore
import SwiftUI

/// The main pane in the mode the user picked. A pinch steps one mode in or out.
internal struct ModeCanvas: View {
    internal let model: DayModel
    @Environment(\.horizontalSizeClass)
    private var sizeClass

    internal var body: some View {
        // With room for both, the reminders are a panel beside the mode, see `RemindersSplit`.
        let isCovered = model.remindersPane.isShown && sizeClass == .compact
        ZStack {
            // Kept under the reminders: taken away, its scroll reports days it passes and comes back on another.
            canvas
                .simultaneousGesture(MagnifyGesture().onEnded { pinch in
                    model.mode = model.mode.zoomed(by: pinch.magnification < 1 ? 1 : -1)
                })
                .opacity(isCovered ? 0 : 1)
                .allowsHitTesting(!isCovered)
                .accessibilityHidden(isCovered)
            if isCovered {
                RemindersView(model: model)
            }
        }
        .alert("Not Saved", isPresented: showsSaveError) {
            // The system's OK button.
        } message: {
            Text(model.remindersPane.saveError ?? "")
        }
    }

    private var showsSaveError: Binding<Bool> {
        Binding {
            model.remindersPane.saveError != nil
        } set: { isShown in
            if !isShown {
                model.remindersPane.saveError = nil
            }
        }
    }

    @ViewBuilder private var canvas: some View {
        switch model.mode {
        case .agenda:
            // One day a page, each with its own scroll up and down.
            TimeScrollView(model: model, axes: .horizontal, perScreen: 1, place: nil, fillsAcross: true) { day in
                AgendaRailView(model: model, day: day)
            }
            // A scroll that touches the sidebar gets its width as an inset on the Mac though it lies beside it, and a
            // swipe then rests that far off the page. A point apart, it gets none.
            .padding(.leading, 1)

        case .day, .threeDays, .twoDays, .week:
            DayTimelineView(model: model)

        case .month:
            MonthGridView(model: model)

        case .year:
            YearView(model: model)
        }
    }
}

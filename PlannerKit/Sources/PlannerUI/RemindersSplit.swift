import SwiftUI

// At file scope: a generic type has no stored static properties.
private let defaultWidth = 320.0
private let widths = 260.0...560.0
private let handleWidth = 8.0

/// The main pane with the Reminders panel on its right while that is on, so both show side by side; dragging the
/// line between them resizes the panel.
/// In compact width there is no room for two: there `ModeCanvas` shows the reminders in place of the view mode.
internal struct RemindersSplit<Content: View>: View {
    internal let model: DayModel
    @ViewBuilder internal let content: Content
    @Environment(\.horizontalSizeClass)
    private var sizeClass
    @AppStorage("remindersPanelWidth")
    private var width = defaultWidth
    /// The width when the drag in progress began.
    @State private var dragStart: Double?

    private var handle: some View {
        Divider()
            .ignoresSafeArea()
            // Wider than the line, so it is easy to grab.
            .overlay {
                Color.clear
                    .frame(width: handleWidth)
                    .contentShape(.rect)
                    #if os(macOS)
                    .pointerStyle(.columnResize)
                    #endif
                    .gesture(
                        DragGesture(coordinateSpace: .global)
                            .onChanged { drag in
                                let start = dragStart ?? width
                                dragStart = start
                                width = min(max(start - drag.translation.width, widths.lowerBound), widths.upperBound)
                            }
                            .onEnded { _ in dragStart = nil }
                    )
            }
            .accessibilityHidden(true)
    }

    internal var body: some View {
        HStack(spacing: 0) {
            content
                // The main pane takes its new width at once while the panel slides: the endless scroll in it
                // cannot follow a width that changes every frame.
                .transaction(value: model.remindersPane.isShown) { $0.animation = nil }
            if model.remindersPane.isShown, sizeClass != .compact {
                handle
                RemindersView(model: model)
                    // The details panel, which a double click opens, covers the reminders and adds no column.
                    .overlay {
                        if model.showsPanel, let entry = model.selectedEntry {
                            DetailPane(model: model, entry: entry)
                                .id(entry.id)
                                .background(.background)
                                .transition(.move(edge: .trailing))
                        }
                    }
                    .frame(width: min(max(width, widths.lowerBound), widths.upperBound))
                    .clipped()
                    .transition(.move(edge: .trailing))
            }
        }
        .animation(.default, value: model.remindersPane.isShown)
        .animation(.default, value: model.showsPanel && model.selectedEntryID != nil)
    }
}

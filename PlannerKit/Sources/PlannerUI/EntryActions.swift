import PlannerCore
import SwiftUI

/// The menu of an entry (Join Call, Hide / Unhide, Mute / Unmute, Copy, Delete), its drag source and, on an
/// event, the drop of a reminder that links the two; shared by blocks and chips.
/// System drag and drop, not a `DragGesture`: on iOS it shares the long press with the menu and leaves scrolling alone.
internal struct EntryActions: ViewModifier {
    internal let entry: TimelineEntry
    /// `TimelineBlock.hiddenTop` for a block, `nil` for a chip, which lands with its start at the pointer.
    internal let hiddenTop: Double?
    internal let model: DayModel
    internal let drag: TimelineDrag
    @Environment(\.openURL)
    private var openURL

    internal func body(content: Content) -> some View {
        content
            .contextMenu {
                if let url = entry.callURL {
                    Button("Join Call", systemImage: "video") { openURL(url) }
                }
                Button(entry.isHidden ? "Unhide" : "Hide", systemImage: entry.isHidden ? "eye" : "eye.slash") {
                    model.setHidden(!entry.isHidden, for: entry.id)
                }
                MuteButtons(entry: entry, model: model)
                CopyEntryButtons(entry: entry, model: model)
                Divider()
                // Asks first, as Delete in the details does.
                Button("Delete", systemImage: "trash", role: .destructive) {
                    Task { await model.delete(entry.id) }
                }
            }
            .modifier(MentionDrop(entry: entry, model: model))
            .draggable(String.self, id: \.self, item: entry.id)
            .dragConfiguration(DragConfiguration(allowMove: true))
            .onDragSessionUpdated { session in
                if session.phase == .initial {
                    drag.grabOffset = hiddenTop.map { $0 + session.location.y } ?? 0
                }
            }
    }
}

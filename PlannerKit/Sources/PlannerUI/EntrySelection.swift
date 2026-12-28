import SwiftUI

/// A click on the text of an entry selects it and shows its details in a popover on it; a double click shows them
/// in the sliding panel. In compact width both open the sheet. The checkbox and Join button stay separate controls.
internal struct EntrySelection: ViewModifier {
    private static let popoverWidth = 420.0
    private static let doubleClick = 2
    /// The system's form has no height of its own in a popover on iPadOS, which then shows a sliver of it.
    #if os(iOS)
    private static let popoverHeight: CGFloat? = 620
    #else
    private static let popoverHeight: CGFloat? = nil
    #endif

    internal let entryID: String
    internal let isSelected: Bool
    internal let model: DayModel
    @Environment(\.horizontalSizeClass)
    private var sizeClass
    /// Whether this view was the one clicked: an entry can be on screen more than once, and one popover is enough.
    @State private var isAnchor = false
    @Environment(\.colorScheme)
    private var colorScheme
    /// The scheme before the selected entry turned dark for its white text; the popover must not inherit that.
    @State private var windowScheme: ColorScheme?

    private var showsPopover: Binding<Bool> {
        Binding {
            isAnchor && isSelected && !model.showsPanel && sizeClass != .compact
        } set: { isShown in
            // Closed by a click elsewhere. Not when the panel took over or another entry was picked meanwhile.
            if !isShown, isAnchor, model.selectedEntryID == entryID, !model.showsPanel {
                model.selectedEntryID = nil
            }
        }
    }

    internal func body(content: Content) -> some View {
        content
            .contentShape(.rect)
            .onTapGesture(count: Self.doubleClick) {
                model.selectedEntryID = entryID
                model.showsPanel = true
            }
            .onTapGesture {
                isAnchor = true
                if !isSelected {
                    windowScheme = colorScheme
                }
                // With nothing selected the panel is closed, so the details go to the popover.
                if model.selectedEntryID == nil {
                    model.showsPanel = false
                }
                model.selectedEntryID = entryID
            }
            .onChange(of: isSelected) { _, isNowSelected in
                if !isNowSelected {
                    isAnchor = false
                }
            }
            .popover(isPresented: showsPopover) {
                if let entry = model.selectedEntry {
                    DetailPane(model: model, entry: entry, isInPopover: true)
                        .id(entry.id)
                        .frame(width: Self.popoverWidth, height: Self.popoverHeight)
                        .environment(\.colorScheme, windowScheme ?? colorScheme)
                }
            }
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
    }
}

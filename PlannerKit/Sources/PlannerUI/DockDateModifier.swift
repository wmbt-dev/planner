#if os(macOS)
import AppKit
import SwiftUI

/// Keeps the Dock icon on today's date and the system's appearance.
internal struct DockDateModifier: ViewModifier {
    @Environment(\.colorScheme)
    private var colorScheme

    internal func body(content: Content) -> some View {
        content
            .task(id: colorScheme) { show() }
            .onReceive(NotificationCenter.default.publisher(for: .NSCalendarDayChanged)) { _ in show() }
    }

    private func show() {
        let tile = NSApplication.shared.dockTile
        let view = NSHostingView(rootView: DockDateIcon(date: .now, isDark: colorScheme == .dark))
        view.frame = NSRect(origin: .zero, size: tile.size)
        tile.contentView = view
        tile.display()
    }
}

extension View {
    /// Draws today's date on the Dock icon when the view appears, and again when the day or the appearance changes.
    internal func dockDate() -> some View {
        modifier(DockDateModifier())
    }
}
#endif

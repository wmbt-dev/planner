#if os(macOS)
import AppKit
import SwiftUI

/// Keeps the Dock icon on today's date and the system's appearance.
internal struct DockDateModifier: ViewModifier {
    @Environment(\.colorScheme)
    private var colorScheme

    /// Draws today's date on the Dock icon; `BackgroundRefresh` calls it when no window is there to.
    internal static func show(isDark: Bool) {
        let tile = NSApplication.shared.dockTile
        let view = NSHostingView(rootView: DockDateIcon(date: .now, isDark: isDark))
        view.frame = NSRect(origin: .zero, size: tile.size)
        tile.contentView = view
        tile.display()
    }

    internal func body(content: Content) -> some View {
        content
            .task(id: colorScheme) { Self.show(isDark: colorScheme == .dark) }
            .onReceive(NotificationCenter.default.publisher(for: .NSCalendarDayChanged)) { _ in
                Self.show(isDark: colorScheme == .dark)
            }
    }
}

extension View {
    /// Draws today's date on the Dock icon when the view appears, and again when the day or the appearance changes.
    internal func dockDate() -> some View {
        modifier(DockDateModifier())
    }
}
#endif

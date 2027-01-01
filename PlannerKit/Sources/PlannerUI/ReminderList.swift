import SwiftUI

// At file scope: a generic type has no stored static properties.
private let margin = 16.0
/// Half the space the rows had between them in a stack, above and below. None at the sides, where the margin is
/// the list's: a row's own inset slides with it on a swipe and shows as a gap between the button and the row.
private let rowInsets = EdgeInsets(top: 1, leading: 0, bottom: 1, trailing: 0)

/// The rows of the Reminders view in the system's list, which gives a reminder its swipe actions; made to look
/// as the stack in a scroll view it replaces: no separators, no background, no minimum row height.
internal struct ReminderList<Content: View>: View {
    @ViewBuilder internal let content: Content
    /// Where the rows begin at rest, in the window; `nil` until it is measured.
    @State private var rowEdge: Double?

    internal var body: some View {
        List {
            content
                .listRowSeparator(.hidden)
                .listRowInsets(rowInsets)
                .listRowBackground(Color.clear)
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .contentMargins(margin, for: .scrollContent)
        .environment(\.defaultMinListRowHeight, 0)
        .onGeometryChange(for: Double.self) { $0.frame(in: .global).minX + margin } action: { rowEdge = $0 }
        .environment(\.reminderRowEdge, rowEdge)
    }
}

extension EnvironmentValues {
    /// Where the rows of the `ReminderList` around begin at rest, in the window: a row knows by it how far a
    /// swipe has slid it.
    @Entry internal var reminderRowEdge: Double?
}

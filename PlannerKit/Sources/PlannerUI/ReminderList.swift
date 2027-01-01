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
    @State private var edge = 0.0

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
        .onGeometryChange(for: Double.self) { $0.frame(in: .global).minX } action: { edge = $0 }
        .environment(\.reminderListEdge, edge)
    }
}

extension EnvironmentValues {
    /// The leading edge of the `ReminderList` around, in the window: a row swiped past it pulls its content back.
    @Entry internal var reminderListEdge = 0.0
}

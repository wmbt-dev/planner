import SwiftUI

// At file scope: a generic type has no stored static properties.
private let margin = 16.0
/// Half the space the rows had between them in a stack, on each side.
private let rowInsets = EdgeInsets(top: 1, leading: margin, bottom: 1, trailing: margin)

/// The rows of the Reminders view in the system's list, which gives a reminder its swipe actions; made to look
/// as the stack in a scroll view it replaces: no separators, no background, no minimum row height.
internal struct ReminderList<Content: View>: View {
    @ViewBuilder internal let content: Content

    internal var body: some View {
        List {
            content
                .listRowSeparator(.hidden)
                .listRowInsets(rowInsets)
                .listRowBackground(Color.clear)
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .contentMargins(.vertical, margin, for: .scrollContent)
        .environment(\.defaultMinListRowHeight, 0)
    }
}

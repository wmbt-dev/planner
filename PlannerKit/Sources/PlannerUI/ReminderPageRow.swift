import SwiftUI

/// Opens one page of the Reminders view: its symbol in its colour, its name and how many reminders are open on it.
internal struct ReminderPageRow: View {
    private static let spacing = 10.0
    private static let verticalPadding = 7.0
    private static let symbolWidth = 22.0

    internal let page: ReminderPage
    internal let pick: () -> Void

    internal var body: some View {
        Button(action: pick) {
            HStack(spacing: Self.spacing) {
                ListSymbol(name: page.symbol)
                    .font(.title3)
                    .foregroundStyle(page.tint)
                    .frame(width: Self.symbolWidth)
                Text(page.title)
                    .fontWeight(.medium)
                    .lineLimit(1)
                Spacer()
                if page.open > 0 {
                    Text(page.open, format: .number)
                        .monospacedDigit()
                        .foregroundStyle(.secondary)
                        .accessibilityLabel("\(page.open) open")
                }
            }
            .padding(.vertical, Self.verticalPadding)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
    }
}

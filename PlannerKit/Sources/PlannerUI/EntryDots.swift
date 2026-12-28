import SwiftUI

/// Stacked source-calendar dots of a merged duplicate.
internal struct EntryDots: View {
    private static let size = 10.0
    private static let overlap = -3.0

    internal let colors: [Color]

    internal var body: some View {
        if !colors.isEmpty {
            HStack(spacing: Self.overlap) {
                ForEach(Array(colors.enumerated()), id: \.offset) { _, color in
                    Circle()
                        .fill(color)
                        .stroke(.background, lineWidth: 1)
                        .frame(width: Self.size, height: Self.size)
                }
            }
            .accessibilityElement()
            .accessibilityLabel("Merged from \(colors.count) calendars")
        }
    }
}

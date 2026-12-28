import SwiftUI

/// The red line at the current time.
internal struct TimelineNowLine: View {
    private static let dotSize = 8.0
    private static let lineHeight = 2.0

    internal let offset: Double

    internal var body: some View {
        Rectangle()
            .frame(height: Self.lineHeight)
            .overlay(alignment: .leading) {
                // Inside the column: the sideways scroll cuts what sticks out, and shows it for a day off screen.
                Circle()
                    .frame(width: Self.dotSize, height: Self.dotSize)
            }
            .foregroundStyle(.red)
            // Zero height centres the line on the current time.
            .frame(height: 0)
            .offset(y: offset)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }
}

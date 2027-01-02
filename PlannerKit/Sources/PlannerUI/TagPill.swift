import SwiftUI

/// One tag of a reminder as a small capsule: in the Tags field of the details and on a row of the Reminders view.
internal struct TagPill: View {
    private static let horizontalPadding = 6.0
    private static let verticalPadding = 1.0

    internal let tag: String

    internal var body: some View {
        Text("#\(tag)")
            .font(.caption)
            .lineLimit(1)
            .padding(.horizontal, Self.horizontalPadding)
            .padding(.vertical, Self.verticalPadding)
            .background(.quaternary, in: .capsule)
    }
}

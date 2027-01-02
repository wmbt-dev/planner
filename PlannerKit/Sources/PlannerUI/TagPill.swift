import SwiftUI

/// One tag of a reminder as a small capsule: in the Tags field of the details and on a row of the Reminders view.
/// As tall as its line of text and no taller: on the baseline of a label next to it, it must not make the row higher.
internal struct TagPill: View {
    private static let horizontalPadding = 6.0

    internal let tag: String

    internal var body: some View {
        Text("#\(tag)")
            .font(.caption)
            .lineLimit(1)
            .padding(.horizontal, Self.horizontalPadding)
            .background(.quaternary, in: .capsule)
    }
}

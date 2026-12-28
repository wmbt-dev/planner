import SwiftUI

/// The line under the palette's list that says what Return does.
internal struct PaletteFooter: View {
    private static let inset = 8.0
    private static let halfInset = 4.0
    private static let keyRadius = 6.0

    /// What Return does.
    internal var title: LocalizedStringKey = "Run Command"

    internal var body: some View {
        HStack {
            Spacer()
            Text(title)
            Image(systemName: "return")
                .padding(Self.halfInset)
                .background(.quaternary, in: .rect(cornerRadius: Self.keyRadius))
        }
        .font(.caption.weight(.medium))
        .foregroundStyle(.secondary)
        .padding(.horizontal)
        .padding(.vertical, Self.inset)
        .accessibilityHidden(true)
    }
}

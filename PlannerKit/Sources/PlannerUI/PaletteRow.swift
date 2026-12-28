import PlannerCore
import SwiftUI

/// One command in the palette's list.
internal struct PaletteRow: View {
    internal static let padding = 7.0
    private static let radius = 9.0
    private static let iconGap = 10.0
    private static let highlightOpacity = 0.1

    internal let command: PaletteCommand
    internal let title: String
    /// Under the title: what highlighted text was read as.
    internal let detail: String?
    /// The keys of the command, where a keyboard is likely.
    internal let shortcut: String?
    internal let isHighlighted: Bool
    internal let isBusy: Bool
    internal let action: () -> Void

    internal var body: some View {
        Button(action: action) {
            HStack(spacing: Self.iconGap) {
                PaletteIcon(command: command, isBusy: isBusy)
                VStack(alignment: .leading) {
                    Text(title)
                        .lineLimit(1)
                    if let detail {
                        Text(detail)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                Spacer()
                if let shortcut {
                    Text(shortcut)
                        .foregroundStyle(.secondary)
                }
            }
            .padding(Self.padding)
            .background(
                isHighlighted ? Color.primary.opacity(Self.highlightOpacity) : .clear,
                in: .rect(cornerRadius: Self.radius)
            )
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isHighlighted ? .isSelected : [])
    }
}

import PlannerCore
import SwiftUI

/// The icon of a row in the command palette; the thinking wombat in its place while the row's text is read.
internal struct PaletteIcon: View {
    private static let size = 24.0
    private static let radius = 6.0

    internal let command: PaletteCommand
    /// Whether the row is being read or added; only text to read shows it.
    internal let isBusy: Bool

    private var isThinking: Bool {
        if case .newFromText = command {
            return isBusy
        }
        return false
    }

    internal var body: some View {
        if isThinking {
            WombatThinking()
                .frame(width: Self.size, height: Self.size)
        } else {
            Image(systemName: command.symbol)
                .font(.caption.weight(.semibold))
                .foregroundStyle(.white)
                .frame(width: Self.size, height: Self.size)
                .background(command.tint, in: .rect(cornerRadius: Self.radius))
                .accessibilityHidden(true)
        }
    }
}

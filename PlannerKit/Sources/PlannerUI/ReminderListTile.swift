import PlannerCore
import SwiftUI

/// Picks one page of the Reminders view, as a tile in its colour: a symbol, how many of its reminders are open,
/// and its name.
internal struct ReminderListTile: View {
    private static let fillOpacity = 0.2
    private static let titleMix = 0.55
    private static let padding = 10.0
    private static let spacing = 8.0
    private static let cornerRadius = 12.0
    private static let width = 136.0

    internal let page: ReminderPage
    internal let isSelected: Bool
    internal let pick: () -> Void

    internal var body: some View {
        let tint = page.tint
        Button(action: pick) {
            VStack(alignment: .leading, spacing: Self.spacing) {
                HStack {
                    ListSymbol(name: page.tileSymbol)
                        .fontWeight(.bold)
                    Spacer()
                    Text(page.open, format: .number)
                        .font(.title2.bold())
                        .monospacedDigit()
                        .accessibilityLabel("\(page.open) open")
                }
                Text(page.title)
                    .fontWeight(.semibold)
                    .lineLimit(1)
            }
            .padding(Self.padding)
            .frame(width: Self.width, alignment: .leading)
            // As a card: pale with a dark title, solid with white text when picked.
            .foregroundStyle(
                isSelected ? AnyShapeStyle(.white) : AnyShapeStyle(tint.mix(with: .primary, by: Self.titleMix))
            )
            .background(tint.opacity(isSelected ? 1 : Self.fillOpacity), in: .rect(cornerRadius: Self.cornerRadius))
            .contentShape(.rect(cornerRadius: Self.cornerRadius))
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

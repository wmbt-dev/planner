#if os(iOS)
import SwiftUI
import UIKit

/// A row of the app's icons; a tap makes one the icon on the Home Screen.
internal struct AppIconPicker: View {
    private static let size = 60.0
    private static let radius = 13.5
    private static let spacing = 16.0
    private static let ringWidth = 3.0
    private static let ringGap = 3.0

    @State private var current = UIApplication.shared.alternateIconName

    internal var body: some View {
        ScrollView(.horizontal) {
            HStack(spacing: Self.spacing) {
                ForEach(AppIconChoice.shown) { choice in
                    Button {
                        Task { await pick(choice) }
                    } label: {
                        // The icon's own file in the app bundle, at the size the Home Screen shows.
                        Image(uiImage: UIImage(named: choice.rawValue + "60x60") ?? UIImage())
                            .resizable()
                            .frame(width: Self.size, height: Self.size)
                            .clipShape(.rect(cornerRadius: Self.radius))
                            .padding(Self.ringGap)
                            .overlay {
                                RoundedRectangle(cornerRadius: Self.radius + Self.ringGap)
                                    .strokeBorder(.tint, lineWidth: choice.iconName == current ? Self.ringWidth : 0)
                            }
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(choice.title)
                    .accessibilityAddTraits(choice.iconName == current ? .isSelected : [])
                }
            }
            .padding(.vertical, Self.ringGap)
        }
        .scrollIndicators(.hidden)
    }

    private func pick(_ choice: AppIconChoice) async {
        // The system shows its own notice of the change; a refusal leaves the icon, and the ring, as they were.
        try? await UIApplication.shared.setAlternateIconName(choice.iconName)
        current = UIApplication.shared.alternateIconName
    }
}
#endif

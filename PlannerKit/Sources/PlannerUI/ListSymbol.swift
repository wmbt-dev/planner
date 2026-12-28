import SwiftUI

/// The symbol the user gave a reminder list: an SF Symbol by its name, or an emoji as it is.
internal struct ListSymbol: View {
    internal let name: String

    internal var body: some View {
        // The names of SF Symbols are ASCII; anything else is an emoji.
        if name.allSatisfy(\.isASCII) {
            Image(systemName: name)
                .accessibilityHidden(true)
        } else {
            Text(name)
                .accessibilityHidden(true)
        }
    }
}

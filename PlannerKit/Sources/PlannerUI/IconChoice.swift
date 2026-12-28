import SwiftUI

/// A round cell for one of the two kinds of list symbol, with a ring around the kind in use.
internal struct IconChoice: ViewModifier {
    private static let side = 36.0
    private static let ringWidth = 2.0
    private static let ringGap = 3.0

    internal let isPicked: Bool

    internal func body(content: Content) -> some View {
        content
            .frame(width: Self.side, height: Self.side)
            .contentShape(.circle)
            .overlay {
                if isPicked {
                    Circle()
                        .strokeBorder(.tint, lineWidth: Self.ringWidth)
                        .padding(-Self.ringGap)
                }
            }
    }
}

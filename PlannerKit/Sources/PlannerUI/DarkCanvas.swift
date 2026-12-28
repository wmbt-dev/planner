import SwiftUI

/// Makes the background of the views inside black in dark mode on the Mac, as it is on iPhone and iPad: the
/// grey of a Mac window washes out the colours drawn on it.
internal struct DarkCanvas: ViewModifier {
    /// How light the dark is, from black at zero: the side panels are a shade off the canvas.
    internal var white = 0.0

    @Environment(\.colorScheme)
    private var colorScheme

    internal func body(content: Content) -> some View {
        #if os(macOS)
        content
            .environment(\.backgroundStyle, colorScheme == .dark ? AnyShapeStyle(Color(white: white)) : nil)
        #else
        content
        #endif
    }
}

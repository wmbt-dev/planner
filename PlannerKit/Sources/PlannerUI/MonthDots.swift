import SwiftUI

/// One dot per event of a day. With more events than fit, a plus takes the last place.
internal struct MonthDots: View {
    private static let limit = 3
    private static let spacing = 1.5
    // Mac text is smaller than iPhone text at the default size, so the dots are too.
    #if os(macOS)
    private static let baseSize = 4.0
    #else
    private static let baseSize = 5.0
    #endif

    internal let colors: [Color]

    @ScaledMetric(relativeTo: .body)
    private var size = Self.baseSize

    internal var body: some View {
        let hasMore = colors.count > Self.limit
        let shown = colors.prefix(hasMore ? Self.limit - 1 : Self.limit)
        HStack(spacing: Self.spacing) {
            ForEach(Array(shown.enumerated()), id: \.offset) { _, color in
                Circle()
                    .fill(color)
                    .frame(width: size, height: size)
            }
            if hasMore {
                Image(systemName: "plus")
                    .resizable()
                    .fontWeight(.heavy)
                    .foregroundStyle(.gray)
                    .frame(width: size, height: size)
            }
        }
        .frame(height: size)
        .accessibilityHidden(true)
    }
}

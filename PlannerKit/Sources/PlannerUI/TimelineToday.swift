import PlannerCore
import SwiftUI

/// A faint column behind today among the days of the hour grid: one behind the day header and the untimed
/// strip, round at the top, and one behind the hours. Nothing for a day alone: it needs no telling apart.
/// Follows the sideways scroll as `TimelineTop` does.
internal struct TimelineToday: View {
    private static let opacity = 0.02
    /// On a dark background the same tint is lost: it takes more to see.
    private static let darkOpacity = 0.1
    /// The radius of the column that starts at the day header.
    internal static let topRadius = 10.0

    internal let model: DayModel
    internal let labelWidth: Double
    /// Day columns on screen once the scroll rests.
    internal let columnCount: Int
    /// How round the top is: the one above the hours is, the one behind them is not.
    internal let radius: Double
    @Binding internal var place: TimeScrollPlace

    @Environment(\.calendar)
    private var calendar
    @Environment(\.colorScheme)
    private var colorScheme

    internal var body: some View {
        // One more than fit: the first is partly scrolled off while the last comes in.
        let today = (0...columnCount).first { index in
            calendar.isDateInToday(model.mode.scrollStart(at: index, from: place.first, calendar: calendar))
        }
        Color.clear
            .overlay(alignment: .leading) {
                if columnCount > 1, let today {
                    let shape = UnevenRoundedRectangle(topLeadingRadius: radius, topTrailingRadius: radius)
                    shape
                        .fill(.tint.opacity(colorScheme == .dark ? Self.darkOpacity : Self.opacity))
                        .frame(width: place.width)
                        .offset(x: place.width * Double(today) - place.shift)
                }
            }
            // Not under the hour labels while it scrolls off.
            .clipped()
            .padding(.leading, labelWidth)
            .allowsHitTesting(false)
    }
}

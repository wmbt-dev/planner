import PlannerCore
import SwiftUI

/// The way to an event in words, such as "25 min by transit · leave by 14:10 · arrive 14:35"; a click opens the
/// route in Apple Maps. Where the window is narrow, as on an iPhone, the times take a line of their own.
internal struct TravelLabel: View {
    internal let travel: Travel
    /// Whether the words say when to leave; not where that time stands beside them.
    internal var namesLeave = true

    @Environment(\.horizontalSizeClass)
    private var sizeClass

    internal var body: some View {
        let parts = travel.estimate.parts(arriving: travel.arrival, now: .now, namesLeave: namesLeave)
        let text = Label {
            if sizeClass == .compact {
                VStack(alignment: .leading) {
                    Text(parts.way)
                    Text(parts.times)
                }
            } else {
                Text("\(parts.way) · \(parts.times)")
            }
        } icon: {
            Image(systemName: travel.estimate.mode.symbolName)
        }
        if let route = travel.route {
            Link(destination: route) { text }
                .accessibilityHint("Opens the route in Maps")
        } else {
            text
        }
    }
}

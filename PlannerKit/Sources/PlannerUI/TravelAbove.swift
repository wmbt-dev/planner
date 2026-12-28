import PlannerCore
import SwiftUI

/// Puts the way to an event above its row on the agenda rail: a see-through card that says how long it takes
/// and when to leave, and opens the route in Apple Maps. Nothing when the Travel Time setting is off or the
/// event has no place the map knows.
internal struct TravelAbove: ViewModifier {
    /// The outline of the card, open below, where it runs into the card of the event.
    internal struct Outline: Shape {
        private static let half = 0.5

        internal let radius: Double

        internal func path(in rect: CGRect) -> Path {
            // Half a line in, so that the line is drawn whole.
            let left = rect.minX + Self.half
            let right = rect.maxX - Self.half
            let top = rect.minY + Self.half
            var path = Path()
            path.move(to: CGPoint(x: left, y: rect.maxY))
            path.addLine(to: CGPoint(x: left, y: top + radius))
            path.addArc(
                tangent1End: CGPoint(x: left, y: top),
                tangent2End: CGPoint(x: left + radius, y: top),
                radius: radius
            )
            path.addLine(to: CGPoint(x: right - radius, y: top))
            path.addArc(
                tangent1End: CGPoint(x: right, y: top),
                tangent2End: CGPoint(x: right, y: top + radius),
                radius: radius
            )
            path.addLine(to: CGPoint(x: right, y: rect.maxY))
            return path
        }
    }

    private static let radius = 8.0
    private static let horizontalPadding = 10.0
    private static let verticalPadding = 5.0
    private static let fillOpacity = 0.08
    private static let lineOpacity = 0.45
    private static let dash = 4.0

    internal let entry: TimelineEntry
    internal let tint: Color
    /// The space between the dots of the rail and its cards.
    internal let inset: Double
    /// The location of the event before this one on its day, which the way can start at.
    internal let previous: String?
    /// A time as the rail writes it in front of its rows; the time to leave stands there.
    internal let timeLabel: (Date) -> AnyView
    /// Told when to leave once that is known, and `nil` when it no longer is: the free time before ends then.
    internal let onLeave: (Date?) -> Void

    @AppStorage(TravelEstimate.isOnKey)
    private var showsTravel = false
    @AppStorage(TravelPlan.defaultsKey)
    private var plans = Data()
    @State private var travel: Travel?

    // shortcut: every event with a location on a day in view asks the map once, which Apple throttles; ask for
    // the next few only when a day holds dozens of them.
    private var question: String {
        "\(showsTravel) \(entry.location ?? "") \(entry.interval?.start ?? .distantPast) \(plans.hashValue)"
            + (previous ?? "")
    }

    private var shape: UnevenRoundedRectangle {
        UnevenRoundedRectangle(topLeadingRadius: Self.radius, topTrailingRadius: Self.radius)
    }

    internal func body(content: Content) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            if let travel, let start = entry.interval?.start, start > .now {
                HStack(alignment: .firstTextBaseline, spacing: 0) {
                    timeLabel(max(travel.estimate.leave(arriving: travel.arrival), .now))
                        .accessibilityLabel("Leave")
                    card(travel)
                        .padding(.leading, inset)
                }
            }
            content
        }
        .onChange(of: travel) {
            onLeave(travel.map { $0.estimate.leave(arriving: $0.arrival) })
        }
        .task(id: question) {
            if let saved = await Travel.saved(for: entry, previous: previous) {
                travel = saved
            }
            travel = await Travel.lookup(for: entry, previous: previous)
        }
    }

    private func card(_ travel: Travel) -> some View {
        TravelLabel(travel: travel, namesLeave: false)
            .font(.caption)
            .foregroundStyle(.secondary)
            .padding(.horizontal, Self.horizontalPadding)
            .padding(.vertical, Self.verticalPadding)
            // As tall as the way is long, and never less than its words.
            .frame(
                maxWidth: .infinity,
                minHeight: AgendaRailCard.height(of: travel.estimate.seconds),
                alignment: .topLeading
            )
            // Reaches under the round corners of the event's card, so the two read as one.
            .padding(.bottom, Self.radius)
            .background(tint.opacity(Self.fillOpacity), in: shape)
            .overlay {
                Outline(radius: Self.radius)
                    .stroke(tint.opacity(Self.lineOpacity), style: StrokeStyle(lineWidth: 1, dash: [Self.dash]))
            }
            .padding(.bottom, -Self.radius)
    }
}

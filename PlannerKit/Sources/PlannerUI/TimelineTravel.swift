import PlannerCore
import SwiftUI

/// The way to an event on the hour grid: a see-through card from the time to leave down to the event, in its
/// column. Nothing when the Travel Time setting is off or the event has no place the map knows.
internal struct TimelineTravel: View {
    private static let radius = 6.0
    private static let padding = 4.0
    private static let gap = 2.0
    private static let fillOpacity = 0.08
    private static let lineOpacity = 0.45
    private static let dash = 4.0
    /// The least height that holds the line of words.
    private static let shortest = 18.0

    internal let block: TimelineBlock
    internal let scale: DayScale
    /// The width of the day.
    internal let width: Double
    /// The location of the event before this one on its day, which the way can start at.
    internal let previous: String?
    /// Where the blocks above this one in its part of the day end: the card starts no higher, to stay in sight.
    internal let ceiling: Double

    @AppStorage(TravelEstimate.isOnKey)
    private var showsTravel = false
    @AppStorage(TravelPlan.defaultsKey)
    private var plans = Data()
    @State private var travel: Travel?

    private var entry: TimelineEntry {
        block.item.entry
    }

    private var question: String {
        "\(showsTravel) \(entry.location ?? "") \(entry.interval?.start ?? .distantPast) \(plans.hashValue)"
            + (previous ?? "")
    }

    internal var body: some View {
        let columnWidth = width / Double(max(block.placement.columnCount, 1))
        Group {
            // Not for an event that began before this day: its way is on the day before.
            if let travel, block.hiddenTop == 0, let start = entry.interval?.start, start > .now,
                let cardTop = top(of: travel) {
                let shape = UnevenRoundedRectangle(topLeadingRadius: Self.radius, topTrailingRadius: Self.radius)
                TravelLabel(travel: travel)
                    .font(.caption2)
                    .lineLimit(1)
                    .foregroundStyle(.secondary)
                    .padding(Self.padding)
                    // Reaches under the round corners of the event's block, so the two read as one.
                    .frame(
                        width: max(columnWidth - Self.gap, 0),
                        height: block.top - cardTop + Self.radius,
                        alignment: .topLeading
                    )
                    .background(block.item.tint.opacity(Self.fillOpacity), in: shape)
                    // Solid under the tint: the hour lines would strike through the words.
                    .background(.background, in: shape)
                    .overlay {
                        TravelAbove.Outline(radius: Self.radius)
                            .stroke(
                                block.item.tint.opacity(Self.lineOpacity),
                                style: StrokeStyle(lineWidth: 1, dash: [Self.dash])
                            )
                    }
                    .clipped()
                    .offset(x: columnWidth * Double(block.placement.column), y: cardTop)
            } else {
                Color.clear
            }
        }
        // shortcut: only to look at, a click goes to the grid under it; the popover of the event has the link.
        .allowsHitTesting(false)
        .task(id: question) {
            if let saved = await Travel.saved(for: entry, previous: previous) {
                travel = saved
            }
            travel = await Travel.lookup(for: entry, previous: previous)
        }
    }

    /// Where the card starts: at the time to leave, the least height above the event for a short way, or under
    /// the entry before when that covers it. `nil` when the entry before leaves too little room for the words:
    /// a sliver of outline says nothing.
    private func top(of travel: Travel) -> Double? {
        TravelEstimate.cardTop(
            leave: scale.offset(for: travel.estimate.leave(arriving: travel.arrival)),
            event: block.top,
            ceiling: ceiling,
            shortest: Self.shortest
        )
    }
}

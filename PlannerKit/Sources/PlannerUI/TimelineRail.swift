import PlannerCore
import SwiftUI

/// The entry blocks, the now line and the drop target for drags.
internal struct TimelineRail: View {
    private static let joinLeadTime = 900.0
    private static let nowOverBlocksOpacity = 0.3

    internal let content: TimelineContent
    internal let model: DayModel
    internal let drag: TimelineDrag

    internal var body: some View {
        let selectedID = model.selectedEntryID
        TimelineView(.everyMinute) { context in
            TimelineColumnsLayout(height: content.scale.height(for: content.day.duration)) {
                ForEach(content.blocks) { block in
                    EntryBlockView(
                        block: block,
                        offersJoin: offersJoin(block.item.entry, now: context.date, leadTime: Self.joinLeadTime),
                        isSelected: block.id == selectedID,
                        model: model,
                        drag: drag
                    )
                    .equatable()
                    #if os(macOS)
                    // shortcut: no resize by touch, the strips would take the scroll; add a long-press grip for iOS.
                    .overlay {
                        EntryResizeHandles(entry: block.item.entry, content: content, model: model, drag: drag)
                    }
                    #endif
                    .layoutValue(key: TimelineColumnsLayout.Block.self, value: block)
                }
            }
            .background(alignment: .topLeading) {
                travel
            }
            // Solid behind the blocks and faint over them, so it never strikes through their text.
            .background(alignment: .top) {
                nowLine(at: context.date)
            }
            .overlay(alignment: .top) {
                nowLine(at: context.date)
                    .opacity(Self.nowOverBlocksOpacity)
            }
        }
        .background {
            TimelineGridClick(content: content, model: model, drag: drag)
        }
        .overlay(alignment: .top) {
            TimelineDropPreview(drag: drag, scale: content.scale, day: content.day)
        }
        .overlay(alignment: .top) {
            TimelineDraftArea(model: model, drag: drag, scale: content.scale, day: content.day)
        }
        .contentShape(.rect)
        .dropDestination(for: String.self) { ids, session in
            drag.show(nil)
            guard let id = ids.first, let landing = landing(of: id, at: session.location) else {
                return
            }
            model.move(id, toStart: landing.start, defaultDuration: TimelineDrag.defaultDuration)
        }
        .dropConfiguration { _ in
            DropConfiguration(operation: .move)
        }
        .onDropSessionUpdated { session in
            switch session.phase {
            case .active, .entering:
                let id = session.localSession?.draggedItemIDs(for: String.self).first
                drag.show(id.flatMap { landing(of: $0, at: session.location) })

            default:
                drag.show(nil)
            }
        }
    }

    /// The ways to the events of the day, behind their blocks; where the days are wide enough to read them.
    @ViewBuilder private var travel: some View {
        if model.mode == .day || model.mode == .twoDays {
            let entries = content.blocks.map(\.item.entry)
            GeometryReader { proxy in
                ForEach(content.blocks) { block in
                    TimelineTravel(
                        block: block,
                        scale: content.scale,
                        width: proxy.size.width,
                        previous: TravelPlan.previousLocation(
                            before: block.item.entry.interval?.start ?? .distantPast,
                            among: entries,
                            not: block.id
                        ),
                        ceiling: ceiling(over: block)
                    )
                }
            }
        }
    }

    /// Where the blocks that start before `block` and share some of its width end; 0 when there are none.
    private func ceiling(over block: TimelineBlock) -> Double {
        func span(_ other: TimelineBlock) -> ClosedRange<Double> {
            let count = Double(max(other.placement.columnCount, 1))
            return (Double(other.placement.column) / count)...(Double(other.placement.column + 1) / count)
        }
        let own = span(block)
        return content.blocks
            .filter { other in
                let theirs = span(other)
                return other.top < block.top && theirs.lowerBound < own.upperBound && own.lowerBound < theirs.upperBound
            }
            .map { min($0.top + $0.height, block.top) }
            .max() ?? 0
    }

    @ViewBuilder
    private func nowLine(at date: Date) -> some View {
        if date >= content.day.start, date < content.day.end {
            TimelineNowLine(offset: content.scale.offset(for: date))
        }
    }

    private func landing(of entryID: String, at location: CGPoint) -> DateInterval? {
        // An entry of any day on screen: dropped here, it moves to this rail's day.
        model.shownEntries.first { $0.id == entryID }.map { entry in
            drag.landing(of: entry, at: location.y, scale: content.scale, day: content.day)
        }
    }
}

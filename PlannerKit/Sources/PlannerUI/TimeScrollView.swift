import PlannerCore
import SwiftUI

// Few items either side of where the view opened: a lazy stack walks every item before the one it shows, so a
// long run made each switch of the mode slow. A scroll that rests far out, or a jump further away, re-anchors.
private let span = 200
private let reanchorDistance = 100
// An item at the edge can be a fraction of a point past it: its width is a share of the room, not whole points.
private let edgeSlack = 0.5
// The iPad lays the pane out once at a sliver of its width while the sidebar comes in. Items built that narrow
// leave the lazy stack with a length far too short for the real ones, and the scroll rests on its last item.
private let narrowestRoom = 150.0

/// The main pane's scroll through time: one item per day, week or year, whichever `model.mode` scrolls by.
/// Scrolls to the day picked elsewhere, and tells `model` where a scroll by hand settles.
internal struct TimeScrollView<Item: View>: View {
    private let model: DayModel
    private let axes: Axis.Set
    private let perScreen: Int?
    private let place: Binding<TimeScrollPlace>?
    private let fillsAcross: Bool
    private let item: (Date) -> Item

    @Environment(\.calendar)
    private var calendar
    @Environment(\.accessibilityReduceMotion)
    private var reduceMotion
    /// Start of item 0. Only the items near the screen are built, so the count costs nothing.
    @State private var anchor: Date
    /// The first item on screen.
    @State private var position = ScrollPosition(id: 0, anchor: .topLeading)
    /// The room the items share: the scroll's size less what bars cover. Measured, and not a container relative
    /// frame: on iOS that keeps the size of the first layout, which comes before the window has its own.
    @State private var room = CGSize.zero

    private var index: Int? {
        position.viewID(type: Int.self)
    }

    internal var body: some View {
        snapping(
            ScrollView(axes) {
                if axes == .horizontal {
                    LazyHStack(alignment: .top, spacing: 0) { items }
                        .scrollTargetLayout()
                } else {
                    LazyVStack(spacing: 0) { items }
                        .scrollTargetLayout()
                }
            }
        )
        .scrollPosition($position, anchor: .topLeading)
        // An endless scroll has no meaningful indicator.
        .scrollIndicators(.hidden, axes: axes)
        .onScrollPhaseChange { _, phase in
            if phase == .idle, let index {
                let first = start(of: index)
                model.scrollSettled(at: first)
                if abs(index) > reanchorDistance {
                    anchor = first
                    position.scrollTo(id: 0, anchor: .topLeading)
                } else if perScreen != nil {
                    // A scroll cut short by the next one can stop beside the item it was sent to.
                    position.scrollTo(id: index, anchor: .topLeading)
                }
            }
        }
        .onChange(of: index) { _, passed in
            if let passed {
                model.scrollPasses(start(of: passed))
            }
        }
        .onChange(of: model.firstShownDay) { _, first in
            scroll(to: first)
        }
        // A new width moves every item, and the scroll would rest between two: put the first one back at the edge.
        // Not a free scroll such as the years: it rests anywhere, and this would undo its opening scroll.
        .onScrollGeometryChange(for: CGSize.self) { geometry in
            // Bars cover the top and the bottom. Not the sides: the Mac reports the sidebar as an inset of a
            // container that is already beside it.
            let insets = geometry.contentInsets
            return CGSize(
                width: geometry.containerSize.width,
                height: geometry.containerSize.height - insets.top - insets.bottom
            )
        } action: { _, size in
            room = size
            if perScreen != nil {
                // After the items have their new size: before it, the scroll would rest where the item was.
                Task { position.scrollTo(id: index ?? 0, anchor: .topLeading) }
            }
        }
    }

    /// Items that share the room wait until it is measured, so none is laid out at a size it will not keep.
    @ViewBuilder private var items: some View {
        if perScreen == nil || room.width >= narrowestRoom {
            builtItems
        }
    }

    private var builtItems: some View {
        ForEach(-span...span, id: \.self) { index in
            // One view whatever the branch: a lazy stack walks every item of a ForEach whose rows vary in count.
            ZStack { item(start(of: index)) }
                .frame(width: length(along: .horizontal), height: length(along: .vertical))
            // The item at the leading edge says how far it is scrolled off. Not derived from the scroll's
            // offset: a lazy stack does not keep unbuilt items at whole multiples of the width.
            .onGeometryChange(for: TimeScrollPlace?.self) { [first = start(of: index)] geometry in
                let frame = geometry.frame(in: .scrollView(axis: .horizontal))
                let leads = frame.minX <= edgeSlack && frame.maxX > edgeSlack
                return leads ? TimeScrollPlace(first: first, shift: -frame.minX, width: frame.width) : nil
            } action: { _, leading in
                if let leading {
                    place?.wrappedValue = leading
                }
            }
        }
    }

    /// Creates a scroll along `axes`, one of them, whose items `item` makes from the day each starts on.
    ///
    /// - Parameters:
    ///   - perScreen: How many items fill the screen; the scroll then comes to rest on the edge of one.
    ///     `nil` leaves the items their own size and the scroll free.
    ///   - place: Kept up to date with where a sideways scroll is, if given.
    ///   - fillsAcross: Whether an item also takes the whole room across the scroll, as a page does.
    internal init(
        model: DayModel,
        axes: Axis.Set,
        perScreen: Int?,
        place: Binding<TimeScrollPlace>?,
        fillsAcross: Bool,
        @ViewBuilder item: @escaping (Date) -> Item
    ) {
        self.fillsAcross = fillsAcross
        self.model = model
        self.axes = axes
        self.perScreen = perScreen
        self.place = place
        self.item = item
        _anchor = State(initialValue: model.firstShownDay)
    }

    @ViewBuilder
    private func snapping(_ scroll: some View) -> some View {
        if perScreen == nil {
            scroll
        } else {
            scroll.scrollTargetBehavior(.viewAligned)
        }
    }

    /// The size of an item along `axis`, or `nil` to leave it its own: before the room is known, in a free
    /// scroll, and across the scroll unless the items are pages.
    private func length(along axis: Axis) -> CGFloat? {
        let whole = axis == .horizontal ? room.width : room.height
        guard let perScreen, whole > 0 else {
            return nil
        }
        if (axis == .horizontal) == (axes == .horizontal) {
            return whole / CGFloat(perScreen)
        }
        return fillsAcross ? whole : nil
    }

    private func start(of index: Int) -> Date {
        model.mode.scrollStart(at: index, from: anchor, calendar: calendar)
    }

    /// Previous, Next, Today and a day picked in the sidebar: the same scroll, animated.
    private func scroll(to first: Date) {
        let target = model.mode.scrollIndex(of: first, from: anchor, calendar: calendar)
        guard target != index else {
            return
        }
        if abs(target) > span {
            anchor = first
            position.scrollTo(id: 0, anchor: .topLeading)
        } else {
            withAnimation(reduceMotion ? nil : .default) {
                position.scrollTo(id: target, anchor: .topLeading)
            }
        }
    }
}

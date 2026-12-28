import SwiftUI

// shortcut: a scroll by hand ends this many months from where the view opened (a century),
// re-anchor when a scroll settles if anyone ever gets there.
private let span = 1_200
/// Milliseconds the width must hold still to count as at rest.
private let restMilliseconds = 150
/// Milliseconds for a scroll to be laid out before the next.
private let layoutMilliseconds = 50

/// Months side by side, one a page, scrolling sideways without an end.
/// Turns to `month` when it changes elsewhere, and sets it as a scroll by hand passes a page.
internal struct MonthPager<Page: View>: View {
    @Binding private var month: Date
    private let page: (Date) -> Page

    @Environment(\.calendar)
    private var calendar
    @Environment(\.accessibilityReduceMotion)
    private var reduceMotion
    /// A date in the month of page 0. Only the pages near the screen are built, so the count costs nothing.
    @State private var anchor: Date
    @State private var position = ScrollPosition(id: 0, anchor: .leading)
    /// Whether the scroll moves by hand: only then does a page that passes set the month.
    @State private var isByHand = false
    /// Puts the page back at the edge once the width has come to rest.
    @State private var settle: Task<Void, Never>?

    internal var body: some View {
        ScrollView(.horizontal) {
            LazyHStack(alignment: .top, spacing: 0) {
                ForEach(-span...span, id: \.self) { index in
                    page(start(of: index))
                        .containerRelativeFrame(.horizontal)
                }
            }
            .scrollTargetLayout()
        }
        .scrollTargetBehavior(.paging)
        .scrollPosition($position, anchor: .leading)
        .scrollIndicators(.hidden)
        // Only as tall as a page: a scroll view takes all the height it is offered.
        .fixedSize(horizontal: false, vertical: true)
        // Not while the width changes: the pages that pass then are not the month the user went to.
        .onChange(of: position.viewID(type: Int.self)) { _, passed in
            if isByHand, let passed, passed != index(of: month) {
                month = start(of: passed)
            }
        }
        .onScrollPhaseChange { old, new in
            isByHand = new == .interacting || new == .decelerating
            // The page it came to rest on, should the last one have passed as the scroll ended.
            if new == .idle, old != .animating, let passed = position.viewID(type: Int.self),
                passed != index(of: month) {
                month = start(of: passed)
            }
        }
        .onChange(of: month) { _, month in
            let target = index(of: month)
            if target != position.viewID(type: Int.self) {
                withAnimation(reduceMotion ? nil : .default) {
                    position.scrollTo(id: target, anchor: .leading)
                }
            }
        }
        // While the width changes the scroll keeps its page by itself. Once it rests the page is put back at the
        // edge, where a first width or a restored one can leave it between two: by offset, since a scroll to the
        // id the position already names goes nowhere, then by id again, which is what keeps the page.
        .onScrollGeometryChange(for: CGFloat.self, of: \.containerSize.width) { _, width in
            let shown = index(of: month)
            settle?.cancel()
            settle = Task { @MainActor in
                try? await Task.sleep(for: .milliseconds(restMilliseconds))
                guard !Task.isCancelled else {
                    return
                }
                position.scrollTo(x: Double(shown + span) * width)
                try? await Task.sleep(for: .milliseconds(layoutMilliseconds))
                position.scrollTo(id: shown, anchor: .leading)
            }
        }
    }

    /// Creates a pager that opens on `month`, whose pages `page` makes from the first day of each month.
    internal init(month: Binding<Date>, @ViewBuilder page: @escaping (Date) -> Page) {
        _month = month
        self.page = page
        _anchor = State(initialValue: month.wrappedValue)
    }

    private func start(of index: Int) -> Date {
        let first = calendar.dateInterval(of: .month, for: anchor)?.start ?? anchor
        return calendar.date(byAdding: .month, value: index, to: first) ?? first
    }

    private func index(of month: Date) -> Int {
        let first = calendar.dateInterval(of: .month, for: month)?.start ?? month
        return calendar.dateComponents([.month], from: start(of: 0), to: first).month ?? 0
    }
}

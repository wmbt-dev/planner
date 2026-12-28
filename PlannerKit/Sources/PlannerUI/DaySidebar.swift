import PlannerCore
import SwiftUI

/// Mini month on top, below it the agenda. Follows the active calendar set.
internal struct DaySidebar: View {
    private static let minWidth = 270.0
    private static let idealWidth = 310.0
    private static let maxWidth = 380.0
    private static let buttonSize = 36.0
    private static let fieldPadding = 12.0
    /// How much of the window background shows in the side panes; the detail pane uses it too.
    internal static let backgroundOpacity = 0.7

    @Bindable internal var model: DayModel
    /// Search text for the agenda.
    @Binding internal var query: String
    /// Goes up with each press of Today; the agenda scrolls back to the day on screen.
    internal let todayTaps: Int
    /// Goes up with each Search command; the search field opens and takes the focus.
    internal var searchTaps = 0
    /// Hides the sidebar; the button for it sits in the bar at the bottom on the Mac.
    internal var onCollapse: () -> Void = {
        // Nothing to do where the system shows its own sidebar button.
    }
    /// Called by a double click on the month's name: the app goes to today.
    internal let onToday: () -> Void
    /// Called when the user picks a day or an entry, so a collapsed split view can go to the timeline.
    internal let onPick: () -> Void

    @Environment(\.verticalSizeClass)
    private var heightClass
    @State private var isSearching = false
    @FocusState private var isSearchFocused: Bool

    /// The picked set's symbol, so a filtered view shows at a glance; the usual dots for "Everything".
    private var actionsSymbolName: String {
        guard let set = model.effectiveSet, set.id != CalendarSet.everythingID else {
            return "ellipsis"
        }
        return set.symbolName ?? "ellipsis"
    }

    internal var body: some View {
        // On an iPhone on its side, a month above the agenda would leave it a single row.
        let layout = heightClass == .compact
            ? AnyLayout(HStackLayout(spacing: 0))
            : AnyLayout(VStackLayout(spacing: 0))
        // Not a safe area bar: the rows would show through behind the month.
        layout {
            MiniMonth(
                day: model.day,
                month: $model.month,
                eventColors: model.eventColors(on:),
                onToday: onToday
            ) { newDay in
                model.show(newDay)
                onPick()
            }
            // Seven columns cannot hold larger digits.
            .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
            .padding([.horizontal, .bottom])
            Divider()
            AgendaList(model: model, query: query, todayTaps: todayTaps, color: model.color(of:), onPick: onPick)
                .scrollEdgeEffectStyle(.soft, for: .bottom)
        }
        #if os(macOS)
        // A bar with a soft edge: the system fades the agenda under the glass buttons, as under the toolbar,
        // without drawing a panel behind them.
        .safeAreaBar(edge: .bottom) {
            HStack {
                // A menu does not take the glass button style here, so it gets the glass itself.
                Menu {
                    Button("Search", systemImage: "magnifyingglass", action: openSearch)
                    Button("Hide Sidebar", systemImage: "sidebar.left", action: onCollapse)
                    Divider()
                    SetMenu(model: model).items
                } label: {
                    Label("Actions", systemImage: actionsSymbolName)
                        .labelStyle(.iconOnly)
                        .frame(width: Self.buttonSize, height: Self.buttonSize)
                        .contentShape(.circle)
                }
                .menuStyle(.button)
                .buttonStyle(.plain)
                .menuIndicator(.hidden)
                .fixedSize()
                .glassEffect(.regular.interactive(), in: .circle)
                if isSearching {
                    searchField
                } else {
                    Spacer()
                }
            }
            .padding([.horizontal, .bottom])
        }
        .toolbar(removing: .sidebarToggle)
        .onChange(of: searchTaps, openSearch)
        #endif
        #if os(iOS)
        // An iPhone's bar holds nothing here, and would leave a gap above the month.
        .toolbarVisibility(Device.isPhone ? .hidden : .automatic, for: .navigationBar)
        #endif
        // Lighter than the system sidebar, so calendar colours and the bold day names stand out.
        .background(.background.opacity(Self.backgroundOpacity), ignoresSafeAreaEdges: .all)
        .navigationSplitViewColumnWidth(min: Self.minWidth, ideal: Self.idealWidth, max: Self.maxWidth)
    }

    #if os(macOS)
    /// Shown by the Search command, closed by Escape.
    private var searchField: some View {
        HStack {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(.secondary)
                .accessibilityHidden(true)
            TextField("Search", text: $query)
                .textFieldStyle(.plain)
                .focused($isSearchFocused)
                .onExitCommand {
                    query = ""
                    isSearching = false
                }
        }
        .padding(.horizontal, Self.fieldPadding)
        .frame(height: Self.buttonSize)
        .glassEffect(.regular, in: .capsule)
        .onAppear { isSearchFocused = true }
    }
    #endif

    private func openSearch() {
        isSearching = true
        isSearchFocused = true
    }
}

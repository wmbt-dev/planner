import CalendarStore
import Combine
import PlannerCore
import SwiftUI

/// The planner window: month and agenda on the left, the day timeline, and details of the selected entry.
public struct PlannerRootView: View {
    private static let inspectorMinWidth = 240.0
    private static let panelWhite = 0.04
    private static let inspectorIdealWidth = 280.0
    private static let inspectorMaxWidth = 340.0
    private static let titleSpacing = 6.0
    private static let debounceSeconds = 0.3
    private static let doubleTap = 2
    private static let barHeight = 44.0
    /// The database, the date or the time zone changed. A sync posts bursts, hence the debounce.
    private static let changes = Publishers.MergeMany(
        [EventKitStore.changedNotification, .NSCalendarDayChanged, .NSSystemTimeZoneDidChange]
            .map { NotificationCenter.default.publisher(for: $0) }
    )
    .debounce(for: .seconds(debounceSeconds), scheduler: DispatchQueue.main)

    @Environment(\.horizontalSizeClass)
    private var sizeClass
    @AppStorage(ViewSwitcherStyle.defaultsKey)
    private var switcher = ViewSwitcherStyle.segments
    @State private var model: DayModel
    @State private var showsSettings = false
    @State private var showsPalette = false
    @State private var query = ""
    @State private var todayTaps = 0
    @State private var searchTaps = 0
    @FocusState private var isSearchFocused: Bool
    @FocusState private var isCanvasFocused: Bool
    @State private var isDrafting = false
    @State private var columns = NavigationSplitViewVisibility.automatic
    // Collapsed (iPhone, narrow iPad window) the split view would open on the sidebar; start on the timeline.
    @State private var compactColumn = NavigationSplitViewColumn.detail

    private var selectedEntry: TimelineEntry? {
        model.selectedEntry
    }

    @ViewBuilder private var detail: some View {
        if let selectedEntry {
            DetailPane(model: model, entry: selectedEntry)
                .id(selectedEntry.id)
                .inspectorColumnWidth(
                    min: Self.inspectorMinWidth,
                    ideal: Self.inspectorIdealWidth,
                    max: Self.inspectorMaxWidth
                )
                .modifier(DarkCanvas(white: Self.panelWhite))
        }
    }

    public var body: some View {
        NavigationSplitView(columnVisibility: $columns, preferredCompactColumn: $compactColumn) {
            DaySidebar(
                model: model,
                query: $query,
                todayTaps: todayTaps,
                searchTaps: searchTaps,
                onCollapse: { columns = .detailOnly },
                onToday: { perform(.today) },
                onPick: { compactColumn = .detail }
            )
            .modifier(DarkCanvas(white: Self.panelWhite))
        } detail: {
            RemindersSplit(model: model) { timeline }
                .modifier(DarkCanvas())
        }
        #if os(iOS)
        .searchable(text: $query, placement: .sidebar, prompt: "Search")
        .searchFocused($isSearchFocused)
        #endif
        .focusedSceneValue(\.performCommand, perform)
        .modifier(PaletteHost(isPresented: $showsPalette, model: model, perform: perform) { showsSettings = true })
        // Outside the timeline, so its toolbars do not cover the inspector.
        .inspector(isPresented: showsDetail(inSheet: false)) { detail }
        // An inspector turns into a sheet by itself in compact width, but that sheet ignores detents.
        .sheet(isPresented: showsDetail(inSheet: true)) {
            detail
                .presentationDetents([.medium, .large])
        }
        // An entry that was hidden or filtered out must not reopen its details when it comes back.
        .onChange(of: selectedEntry == nil) { _, isGone in
            if isGone {
                model.selectedEntryID = nil
            }
        }
        .modifier(EntryDeletion(model: model))
        #if os(iOS)
        .sheet(isPresented: $showsSettings) { SettingsView(model: model) }
        #endif
        .task(id: model.reloads) { await model.load() }
        .modifier(SettingsSync(model: model))
        .modifier(WhatsNewOnUpdate())
        .modifier(WeatherRefresh())
        .modifier(FocusFilterSync(model: model))
        .modifier(WidgetRefresh(model: model))
        .modifier(NotificationRefresh(model: model))
        .onReceive(Self.changes) { _ in model.reload() }
        #if os(macOS)
        .dockDate()
        #endif
    }

    private var timeline: some View {
        ModeCanvas(model: model)
            #if os(macOS)
            // With keyboard navigation on, the window would start with a focus ring on the first toolbar button.
            // The canvas takes the first focus and shows no ring; Tab still reaches every control.
            .focusable()
            .focusEffectDisabled()
            .focused($isCanvasFocused)
            .defaultFocus($isCanvasFocused, true)
            // No separator line between the toolbar and the date below it.
            .toolbarBackgroundVisibility(.hidden, for: .windowToolbar)
            #endif
            // Larger text leaves no width for the blocks; the entry details show it at any size.
            .dynamicTypeSize(...DynamicTypeSize.accessibility1)
            // A plain inset, not a bar: a bar gets the system's scroll edge tint, a lighter box in dark mode.
            .safeAreaInset(edge: .top, spacing: 0) {
                VStack(alignment: .leading) {
                    ModeTitle(model: model)
                        .onTapGesture(count: Self.doubleTap) { perform(.today) }
                        .accessibilityAddTraits(.isButton)
                        .accessibilityAction(named: "Go to Today") { perform(.today) }
                        .font(.title)
                        .dynamicTypeSize(...DynamicTypeSize.accessibility2)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal)
                        .padding(.bottom, Self.titleSpacing)
                    if let accessMessage = model.accessMessage {
                        Label(accessMessage, systemImage: "lock.fill")
                            .font(.callout)
                            .padding([.horizontal, .bottom])
                    }
                    FocusBanner(model: model)
                }
            }
            // Names the window and the back button; the large date above replaces it on screen.
            .navigationTitle(model.day.formatted(.dateTime.weekday().day().month()))
            .toolbar(removing: .title)
            .toolbar { toolbar }
            #if os(iOS)
            .toolbarTitleDisplayMode(.inline)
            // While a new event is typed on the grid, the buttons and the double tap area are out of its way.
            .onPreferenceChange(IsDraftingKey.self) { [$isDrafting] in $isDrafting.wrappedValue = $0 }
            .safeAreaBar(edge: .bottom) {
                if !isDrafting {
                    floatingButtons
                }
            }
            // The two buttons float over the hours, with no band behind them.
            .scrollEdgeEffectHidden(true, for: .bottom)
            // Nor a line between the buttons and the date under them.
            .scrollEdgeEffectHidden(true, for: .top)
            .toolbarBackgroundVisibility(.hidden, for: .navigationBar)
            #endif
    }

    @ToolbarContentBuilder private var toolbar: some ToolbarContent {
        #if os(macOS)
        // The button that hides the sidebar is at its bottom, so this is the way back.
        if columns == .detailOnly {
            ToolbarItem(placement: .navigation) {
                Button("Show sidebar", systemImage: "sidebar.left") { columns = .all }
            }
        }
        // One toolbar item draws one glass pill around the three buttons; an item group draws them apart.
        ToolbarItem(placement: .navigation) {
            HStack(spacing: 0) { dayButtons }
        }
        ToolbarItem(placement: .navigation) { addButton }
        #else
        if sizeClass == .regular {
            ToolbarItemGroup(placement: .topBarLeading) { dayButtons }
        }
        // No Commands button: a double tap between the two buttons at the bottom opens them.
        #endif
        if switcher == .scale {
            // The scale stands bare at the right, beside the reminders button.
            ToolbarSpacer(.flexible, placement: .primaryAction)
            ToolbarItem(placement: .primaryAction) { ViewModePicker(model: model) }
                .sharedBackgroundVisibility(.hidden)
        } else {
            ToolbarItem(placement: .primaryAction) { ViewModePicker(model: model) }
            // At the far right, over the panel it opens.
            ToolbarSpacer(.flexible, placement: .primaryAction)
        }
        if !model.shownInvitations.isEmpty {
            ToolbarItem(placement: .primaryAction) { InvitationsMenu(model: model) }
        }
        ToolbarItem(placement: .primaryAction) { RemindersToggle(model: model) }
    }

    #if os(iOS)
    // Not a bottom toolbar: next to an inspector that spans the whole iPad window and covers the sidebar.
    private var floatingButtons: some View {
        HStack {
            SetMenu(model: model) { showsSettings = true }
                .buttonStyle(.glass)
            Color.clear
                .frame(maxWidth: .infinity)
                .frame(height: Self.barHeight)
                .contentShape(.rect)
                .onTapGesture(count: Self.doubleTap) { showsPalette = true }
                .accessibilityAddTraits(.isButton)
                .accessibilityLabel("Commands")
            addButton
                .labelStyle(.iconOnly)
                .buttonStyle(.glassProminent)
        }
        .buttonBorderShape(.circle)
        .controlSize(.large)
        .padding(.horizontal)
    }
    #endif

    @ViewBuilder private var dayButtons: some View {
        Button("Previous", systemImage: "chevron.left") { step(by: -1) }
        Button("Today") { perform(.today) }
        Button("Next", systemImage: "chevron.right") { step(by: 1) }
    }

    private var addButton: some View {
        AddMenu(model: model)
    }

    /// Creates the planner on the system calendars; pass `DayModel()` for fixture data.
    public init(model: DayModel = DayModel(store: EventKitStore())) {
        _model = State(initialValue: model)
    }

    private func showsDetail(inSheet: Bool) -> Binding<Bool> {
        Binding {
            // In regular width a single click shows the details in a popover on the entry, see `EntrySelection`.
            // Beside the Reminders panel there is no third column: the details cover it, see `RemindersSplit`.
            let inInspector = sizeClass != .compact && model.showsPanel && !model.remindersPane.isShown
            return selectedEntry != nil && (inSheet ? sizeClass == .compact : inInspector)
        } set: { isShown in
            if !isShown {
                model.selectedEntryID = nil
            }
        }
    }

    /// Runs a command of the menu bar, see `PlannerCommands`.
    private func perform(_ command: ShortcutCommand) {
        switch command {
        case .commandPalette, .commandPaletteAlternate:
            showsPalette = true

        case .newEvent:
            model.startNew(.event)

        case .newReminder:
            model.startNew(.reminder)

        case .nextDay, .previousDay:
            step(by: command == .nextDay ? 1 : -1)

        case .refresh:
            model.refresh()

        case .search:
            columns = .all
            compactColumn = .sidebar
            searchTaps += 1
            isSearchFocused = true

        case .today:
            model.show(.now)
            // The day may already be today while the sidebar looks elsewhere.
            model.month = .now
            todayTaps += 1

        case .toggleSidebar:
            columns = columns == .detailOnly ? .all : .detailOnly

        case .viewAgenda, .viewDay, .viewMonth, .viewThreeDays, .viewTwoDays, .viewWeek, .viewYear, .zoomIn, .zoomOut:
            model.mode = command.mode(from: model.mode)
            // In compact width the reminders are in the mode's place; beside it they stay.
            model.remindersPane.isShown = model.remindersPane.isShown && sizeClass != .compact

        case .viewReminders:
            model.remindersPane.isShown.toggle()
        }
    }

    /// Moves by what the mode shows: a day, three days, a week, a month or a year.
    private func step(by steps: Int) {
        model.show(model.mode.moved(model.day, by: steps, calendar: .current))
    }
}

#Preview {
    PlannerRootView(model: DayModel())
}

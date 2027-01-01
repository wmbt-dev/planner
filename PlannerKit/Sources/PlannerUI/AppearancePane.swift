import PlannerCore
import SwiftUI

/// The settings pane for how the app looks: a section per choice.
internal struct AppearancePane: View {
    private static let previewHeight = 60.0
    private static let pillInset = 10.0
    private static let pillRadius = 10.0

    @AppStorage(ViewSwitcherStyle.defaultsKey)
    private var switcher = ViewSwitcherStyle.segments

    @AppStorage(WombatStyle.defaultsKey)
    private var wombat = WombatStyle.pixel

    @AppStorage(WombatThought.defaultsKey)
    private var thought = WombatThought.earTwitch

    @AppStorage(WombatThinking.looksLeftKey)
    private var looksLeft = true

    #if os(macOS)
    @AppStorage(PlannerAppDelegate.menuBarWombatKey)
    private var menuBarIsWombat = false
    #endif

    @AppStorage(TimelineStrip.rowsKey)
    private var allDayRows = TimelineStrip.defaultRows

    /// The style of the wombat, then how the small one thinks.
    private var wombatSection: some View {
        Section {
            wombatStyles
            Picker("Movement", selection: $thought) {
                ForEach(WombatThought.allCases) { thought in
                    Text(thought.title).tag(thought)
                }
            }
            Picker("Looks", selection: $looksLeft) {
                Text("Left").tag(true)
                Text("Right").tag(false)
            }
            LabeledContent("Preview") { WombatThinking() }
            #if os(macOS)
            // The wombat there is this one standing still, in the style and the movement picked above, looking right.
            Picker("Menu Bar Icon", selection: $menuBarIsWombat) {
                Text("Calendar").tag(false)
                Text("Wombat").tag(true)
            }
            #endif
        } header: {
            Text("Wombat")
        } footer: {
            Text("""
                The wombat keeps you company where there is nothing to show, \
                and thinks beside the title while a new entry is read from your words.
                """)
        }
    }

    /// A pill for each style with its wombat in it; the picked one is outlined.
    private var wombatStyles: some View {
        HStack {
            ForEach(WombatStyle.allCases, id: \.self) { style in
                Button {
                    wombat = style
                } label: {
                    Image(decorative: WombatMood.nothingPlanned.imageName(in: style), bundle: .main)
                        .resizable()
                        .scaledToFit()
                        .frame(height: Self.previewHeight)
                        .foregroundStyle(.secondary)
                        .padding(Self.pillInset)
                        .overlay {
                            RoundedRectangle(cornerRadius: Self.pillRadius)
                                .strokeBorder(style == wombat ? AnyShapeStyle(.tint) : AnyShapeStyle(.quaternary))
                        }
                        .contentShape(.rect(cornerRadius: Self.pillRadius))
                }
                .buttonStyle(.plain)
                .accessibilityLabel(style.title)
                .accessibilityAddTraits(style == wombat ? .isSelected : [])
                .help(style.title)
            }
        }
        .frame(maxWidth: .infinity)
    }

    private var allDay: some View {
        Section {
            Stepper("All-day rows: \(allDayRows)", value: $allDayRows, in: TimelineStrip.rowsRange)
        } footer: {
            Text("How many rows of all-day entries show above the timeline. With more, the strip scrolls.")
        }
    }

    internal var body: some View {
        Form {
            Section {
                Picker("View switcher", selection: $switcher) {
                    ForEach(ViewSwitcherStyle.allCases.reversed(), id: \.self) { style in
                        Text(style.title).tag(style)
                    }
                }
            } footer: {
                Text("How the toolbar switches between Agenda, Day, 3 Days, Week, Month and Year.")
            }
            allDay
            DayHoursSection()
            TimeZonesSection()
            WeatherSection()
            TravelSection()
            wombatSection
            #if os(iOS)
            Section("App Icon") { AppIconPicker() }
            #endif
        }
        .formStyle(.grouped)
        .navigationTitle("Appearance")
    }
}

import PlannerCore
import SwiftUI

/// The rows of an event's form for the way to it: whether it has a travel time at all, where the way starts,
/// how early to be there and by what. "Default" means what the settings say. Nothing when the Travel Time
/// setting is off or the event is not one to travel to.
internal struct TravelPlanRow: View {
    /// What the menu holds for an address typed here, whatever it is.
    private static let custom = TravelPlan.Start.custom("")

    /// The id of the entry, which its travel plan is kept by.
    internal let entryID: String
    internal let start: Date
    internal let isAllDay: Bool

    @AppStorage(TravelEstimate.isOnKey)
    private var showsTravel = false
    @AppStorage(SavedPlace.startKey)
    private var usualStart = SavedPlace.currentLocation
    @AppStorage(SavedPlace.defaultsKey)
    private var storedPlaces = Data()
    @AppStorage(TravelMode.defaultsKey)
    private var defaultMode = TravelMode.car
    @AppStorage(TravelPlan.earlyKey)
    private var defaultEarly = 0
    @AppStorage(TravelPlan.defaultsKey)
    private var plans = Data()
    @State private var address = ""
    @FocusState private var isTyping: Bool

    private var plan: Binding<TravelPlan> {
        Binding {
            TravelPlan.all(in: plans)[entryID] ?? TravelPlan()
        } set: { plan in
            plans = TravelPlan.data(TravelPlan.all(in: plans), setting: plan, for: entryID)
        }
    }

    private var isCustom: Bool {
        if case .custom = plan.wrappedValue.start {
            return true
        }
        return false
    }

    private var origin: Binding<TravelPlan.Start?> {
        Binding {
            isCustom ? Self.custom : plan.wrappedValue.start
        } set: { picked in
            plan.wrappedValue.start = picked == Self.custom ? .custom(address) : picked
        }
    }

    @ViewBuilder private var pickers: some View {
        let places = SavedPlace.all(in: storedPlaces)
        let usual = TravelPlan.defaultStart(stored: usualStart, places: places)
        let starts: [TravelPlan.Start] = [.current] + places.filter(\.isUsable).map { .saved($0.name) } + [.previous]
        Picker("From", selection: origin) {
            Text("Default (\(usual.title))").tag(TravelPlan.Start?.none)
            ForEach(starts, id: \.self) { start in
                Text(start.title).tag(TravelPlan.Start?.some(start))
            }
            Text("Custom…").tag(TravelPlan.Start?.some(Self.custom))
        }
        if isCustom {
            customField
        }
        Picker("Arrive", selection: plan.early) {
            Text("Default (\(TravelPlan.earlyTitle(defaultEarly)))").tag(Int?.none)
            ForEach(TravelPlan.earlyOptions, id: \.self) { minutes in
                Text(TravelPlan.earlyTitle(minutes)).tag(Int?.some(minutes))
            }
        }
        Picker("By", selection: plan.mode) {
            Text("Default (\(defaultMode.title))").tag(TravelMode?.none)
            ForEach(TravelMode.allCases, id: \.self) { mode in
                Text(mode.title).tag(TravelMode?.some(mode))
            }
        }
    }

    private var customField: some View {
        TextField("Address", text: $address, prompt: Text("Address"))
            .autocorrectionDisabled()
            .focused($isTyping)
            .onSubmit(save)
            // Saved when left, not on every key: each address is a search of the map.
            .onChange(of: isTyping) {
                if !isTyping {
                    save()
                }
            }
            .onAppear {
                if case let .custom(saved) = plan.wrappedValue.start {
                    address = saved
                }
            }
    }

    internal var body: some View {
        if showsTravel, TravelEstimate.isShown(start: start, isAllDay: isAllDay, now: .now) {
            Toggle("Travel Time", isOn: Binding { !plan.wrappedValue.isOff } set: { plan.wrappedValue.isOff = !$0 })
            if !plan.wrappedValue.isOff {
                pickers
            }
        }
    }

    private func save() {
        plan.wrappedValue.start = .custom(address.trimmingCharacters(in: .whitespaces))
    }
}

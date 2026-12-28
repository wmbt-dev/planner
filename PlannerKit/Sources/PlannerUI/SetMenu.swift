import PlannerCore
import SwiftUI

/// The calendar set button: pick a set, show hidden events, and open the settings where the Mac has no menu for it.
internal struct SetMenu: View {
    @Bindable internal var model: DayModel
    /// Opens the settings, which the owner presents. Only the menu itself has the item, and only
    /// iPhone and iPad show it: the Mac uses `items` and has "Settings…" in the app menu.
    internal var onSettings: () -> Void = {
        // Nothing to open where `items` are used alone.
    }

    // Picking a set by hand overrides an active Focus filter; otherwise the pick would do nothing.
    private var setID: Binding<String> {
        Binding {
            model.effectiveSet?.id ?? model.activeSetID
        } set: { newID in
            model.activeSetID = newID
            model.focusSetID = nil
        }
    }

    internal var body: some View {
        Menu {
            items
            Button("Settings…", systemImage: "gear", action: onSettings)
        } label: {
            if let symbolName = model.effectiveSet?.symbolName {
                Image(systemName: symbolName)
            } else {
                Text(model.effectiveSet?.code ?? "")
            }
        }
        .accessibilityLabel("Calendar set: \(model.effectiveSet?.name ?? "")")
    }

    /// What the menu holds, for a menu that has other items too.
    @ViewBuilder internal var items: some View {
        Group {
            Picker("Calendar set", selection: setID) {
                ForEach(model.sets) { set in
                    if let symbolName = set.symbolName {
                        Label(set.name, systemImage: symbolName)
                    } else {
                        Text(set.name)
                    }
                }
            }
            .pickerStyle(.inline)
            Toggle("Show hidden", isOn: $model.showsHidden)
            Toggle("Show completed", isOn: $model.showsCompleted)
        }
    }
}

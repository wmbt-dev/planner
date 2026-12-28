import PlannerCore
import SwiftUI

/// The one switcher of the view mode. In the look the user picked in the settings: a scale, or
/// segments where there is room and a menu in compact width.
internal struct ViewModePicker: View {
    @Bindable internal var model: DayModel

    @Environment(\.horizontalSizeClass)
    private var sizeClass

    @AppStorage(ViewSwitcherStyle.defaultsKey)
    private var style = ViewSwitcherStyle.segments

    /// In compact width, where the reminders are in the mode's place, picking a mode also leaves them.
    private var mode: Binding<ViewMode> {
        Binding {
            model.mode
        } set: { mode in
            model.mode = mode
            model.remindersPane.isShown = model.remindersPane.isShown && sizeClass != .compact
        }
    }

    private var picker: some View {
        Picker("View", selection: mode) {
            ForEach(ViewMode.zoomOrder, id: \.self) { mode in
                Text(mode.title)
            }
        }
    }

    internal var body: some View {
        if style == .scale {
            ModeScaleView(mode: mode, isCompact: sizeClass == .compact)
        } else if sizeClass == .compact {
            picker
                .pickerStyle(.menu)
        } else {
            picker
                .pickerStyle(.segmented)
        }
    }
}

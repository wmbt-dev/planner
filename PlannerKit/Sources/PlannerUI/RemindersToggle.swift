import SwiftUI

/// Shows or closes the Reminders panel on the right of the main pane; in compact width it takes the pane's place.
internal struct RemindersToggle: View {
    @Bindable internal var model: DayModel

    internal var body: some View {
        Toggle("Reminders", systemImage: "checklist", isOn: $model.remindersPane.isShown)
            .help("Every reminder, by list")
    }
}

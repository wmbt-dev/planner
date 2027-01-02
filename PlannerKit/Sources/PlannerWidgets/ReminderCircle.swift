import SwiftUI

/// The circle of a reminder. The system draws it ticked at the tap, before the intent has run.
internal struct ReminderCircle: ToggleStyle {
    internal func makeBody(configuration: Configuration) -> some View {
        Image(systemName: configuration.isOn ? "checkmark.circle.fill" : "circle")
    }
}

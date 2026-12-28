import PlannerCore
import SwiftUI

/// Mute or Unmute, for the menu and the details of an entry; a repeating event asks whether to mute this one or
/// all of them. Mutes Planner's own notifications only and writes nothing to the calendar.
internal struct MuteButtons: View {
    internal let entry: TimelineEntry
    internal let model: DayModel

    internal var body: some View {
        // Fixtures never notify, and their mutes are not saved.
        if model.showsRealData {
            if model.mutes.coversCalendars(of: entry) {
                // Unmuting the entry would change nothing.
                Label("Calendar Muted in Settings", systemImage: "bell.slash")
                    .foregroundStyle(.secondary)
                    .help("Calendar Muted in Settings")
            } else if model.mutes.covers(entry) {
                Button("Unmute", systemImage: "bell") { model.unmute(entry) }
                    .help("Unmute")
            } else if entry.isRepeating, entry.kind == .event {
                Menu("Mute", systemImage: "bell.slash") {
                    Button("This Event") { model.mute(entry, wholeSeries: false) }
                    Button("All Events") { model.mute(entry, wholeSeries: true) }
                }
                .fixedSize()
                .help("Mute")
            } else {
                Button("Mute", systemImage: "bell.slash") { model.mute(entry, wholeSeries: false) }
                    .help("Mute")
            }
        }
    }
}

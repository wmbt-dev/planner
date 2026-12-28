import PlannerCore
import SwiftUI

/// The Reminders view narrowed to the reminders linked with one event: it names the event, and Show All goes
/// back to every reminder.
internal struct LinkedReminders: View {
    private static let rowSpacing = 2.0
    private static let padding = 16.0
    private static let titleLines = 2

    internal let model: DayModel
    internal let sections: [ReminderSection]
    /// The title of the event.
    internal let event: String
    internal let ids: [String]

    private var header: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading) {
                Text("Linked Reminders")
                    .font(.title.bold())
                    .lineLimit(1)
                    .accessibilityAddTraits(.isHeader)
                Label(event, systemImage: "calendar")
                    .foregroundStyle(.secondary)
                    .lineLimit(Self.titleLines)
                    .accessibilityLabel("Linked with the event \(event)")
            }
            Spacer()
            Button("Show All") { model.remindersPane.linked = nil }
                .controlSize(.small)
                .help("Show every reminder again")
        }
        .padding([.horizontal, .top], Self.padding)
    }

    internal var body: some View {
        let missing = ids.count - sections.flatMap(\.rows).count { ids.contains($0.item.externalID) }
        VStack(alignment: .leading, spacing: 0) {
            header
            ScrollView {
                LazyVStack(alignment: .leading, spacing: Self.rowSpacing) {
                    ReminderGroupsView(model: model, sections: sections, scope: .linked(ids))
                    if missing > 0 {
                        // The view lists what it has read: no completed ones while they are off, none of a list
                        // the calendar set leaves out, and none that was deleted.
                        Text("\(missing) not shown: completed, deleted, or in a list that is not on screen.")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                            .padding(.top, Self.padding)
                    }
                }
                .padding(Self.padding)
            }
        }
    }
}

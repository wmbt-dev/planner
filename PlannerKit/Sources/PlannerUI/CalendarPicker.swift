import PlannerCore
import SwiftUI

/// Picks the calendar of an event or the list of a reminder, by account, each with its colour.
internal struct CalendarPicker: View {
    internal let title: String
    internal let calendars: [CalendarInfo]
    internal let isForReminders: Bool
    @Binding internal var selection: String?
    /// The name of the choice of no calendar, where there is one: the settings' "System Default".
    internal var noneTitle: String?

    /// By account: calendars of different accounts often share a name.
    /// Only those that accept changes, and the one picked, which for a read-only entry does not.
    private var accounts: [String: [CalendarInfo]] {
        let choices = calendars.filter { calendar in
            calendar.isReminderList == isForReminders && (calendar.allowsModifications || calendar.id == selection)
        }
        return Dictionary(grouping: choices, by: \.accountName)
    }

    internal var body: some View {
        let grouped = accounts
        if grouped.isEmpty {
            Text(isForReminders ? "No reminder list accepts changes." : "No calendar accepts new events.")
                .foregroundStyle(.secondary)
        } else {
            Picker(title, selection: $selection) {
                if let noneTitle {
                    Text(noneTitle).tag(String?.none)
                }
                ForEach(grouped.keys.sorted(), id: \.self) { account in
                    Section(account) {
                        ForEach(grouped[account] ?? []) { calendar in
                            Label {
                                Text(calendar.name)
                            } icon: {
                                Image(systemName: "circle.fill")
                                    .symbolRenderingMode(.palette)
                                    .foregroundStyle(Color(hex: calendar.colorHex))
                                    .accessibilityHidden(true)
                            }
                            .tag(Optional(calendar.id))
                        }
                    }
                }
            }
        }
    }
}

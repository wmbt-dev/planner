import PlannerCore
import SwiftUI

/// A switch per calendar in a section per account, each with its colour. Reminder lists have a hollow dot.
internal struct CalendarToggles: View {
    internal let calendars: [CalendarInfo]
    /// Goes before the account in the title of each section.
    internal var titlePrefix = ""
    @Binding internal var selection: Set<String>

    internal var body: some View {
        // By account: calendars of different accounts often share a name.
        let accounts = Dictionary(grouping: calendars, by: \.accountName)
        ForEach(accounts.keys.sorted(), id: \.self) { account in
            Section(titlePrefix + (account.isEmpty ? "Other" : account)) {
                ForEach(accounts[account] ?? []) { calendar in
                    Toggle(isOn: includes(calendar.id)) {
                        Label {
                            Text(calendar.name)
                        } icon: {
                            Image(systemName: calendar.isReminderList ? "circle" : "circle.fill")
                                .foregroundStyle(Color(hex: calendar.colorHex))
                        }
                    }
                }
            }
        }
    }

    private func includes(_ calendarID: String) -> Binding<Bool> {
        Binding {
            selection.contains(calendarID)
        } set: { isOn in
            if isOn {
                selection.insert(calendarID)
            } else {
                selection.remove(calendarID)
            }
        }
    }
}

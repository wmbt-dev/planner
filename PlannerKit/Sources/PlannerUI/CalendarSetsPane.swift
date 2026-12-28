import PlannerCore
import SwiftUI

/// The settings pane that lists the user's calendar sets; a set opens in `SetEditor`, which also deletes it.
/// The built-in "Everything" set comes first: it cannot be changed, and holds where new entries go by default.
internal struct CalendarSetsPane: View {
    internal let model: DayModel
    @State private var editedSet: CalendarSet?

    @AppStorage(NewEntryDefault.calendarKey)
    private var calendarID: String?

    @AppStorage(NewEntryDefault.listKey)
    private var listID: String?

    internal var body: some View {
        Form {
            everything
            Section {
                // "Everything" is built in and not the user's to change.
                ForEach(model.sets.filter { $0.id != CalendarSet.everythingID }) { set in
                    Button(set.name, systemImage: set.symbolName ?? SetEditor.defaultSymbolName) {
                        editedSet = set
                    }
                    .accessibilityHint("Edits the set")
                }
                Button("New Set…", systemImage: "plus") {
                    editedSet = CalendarSet(
                        id: UUID().uuidString,
                        name: "",
                        symbolName: SetEditor.defaultSymbolName,
                        code: "",
                        calendarIDs: []
                    )
                }
            } header: {
                Text("Your Sets")
            } footer: {
                Text("A set shows only its calendars and reminder lists. Pick the set to show from the set menu.")
            }
        }
        .formStyle(.grouped)
        .navigationTitle("Calendar Sets")
        // The fixture sets are not the user's to change.
        .disabled(!model.showsRealData)
        .sheet(item: $editedSet) { SetEditor(model: model, set: $0) }
    }

    private var everything: some View {
        Section {
            CalendarPicker(
                title: "Default Calendar",
                calendars: model.calendars,
                isForReminders: false,
                selection: valid($calendarID, in: newEventCalendars(model.calendars)),
                noneTitle: "System Default"
            )
            CalendarPicker(
                title: "Default Reminder List",
                calendars: model.calendars,
                isForReminders: true,
                selection: valid($listID, in: ReminderDraft.lists(in: model.calendars)),
                noneTitle: "System Default"
            )
        } header: {
            Label("Everything", systemImage: "lock")
        } footer: {
            Text(
                "Everything shows all calendars and lists and cannot be changed. Its picks are where a new event "
                    + "or reminder starts, also in a set of yours that has none of its own."
            )
        }
    }

    /// Shows a pick that is gone or no longer accepts changes as the system's default, which is what is used.
    private func valid(_ stored: Binding<String?>, in choices: [CalendarInfo]) -> Binding<String?> {
        Binding {
            NewEntryDefault.id(stored: stored.wrappedValue, in: choices)
        } set: { picked in
            stored.wrappedValue = picked
        }
    }
}

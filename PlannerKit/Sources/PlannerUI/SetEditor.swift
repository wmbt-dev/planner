import PlannerCore
import SwiftUI

/// Form for a new or an existing calendar set: name, symbol, calendars, and Delete for one that exists.
internal struct SetEditor: View {
    internal static let defaultSymbolName = "star"
    internal static let symbols = [
        ("Star", defaultSymbolName),
        ("Home", "house"),
        ("Work", "briefcase"),
        ("Person", "person"),
        ("People", "person.2"),
        ("Heart", "heart"),
        ("School", "graduationcap"),
        ("Book", "book"),
        ("Travel", "airplane"),
        ("Fitness", "dumbbell"),
        ("Games", "gamecontroller"),
        ("Music", "music.note"),
        ("Shopping", "cart"),
        ("Nature", "leaf"),
    ]

    #if os(macOS)
    private static let minHeight = 640.0
    #endif

    internal let model: DayModel
    @Environment(\.dismiss)
    private var dismiss
    @State private var draft: CalendarSet
    @State private var confirmsDelete = false

    private var name: String {
        draft.name.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    internal var body: some View {
        NavigationStack {
            Form { fields }
            .formStyle(.grouped)
            .navigationTitle("Calendar Set")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel", role: .cancel) { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        draft.name = name
                        model.save(draft)
                        dismiss()
                    }
                    .disabled(name.isEmpty || draft.calendarIDs.isEmpty)
                }
            }
        }
        .presentationSizing(.form)
        #if os(macOS)
        // Tall enough for the calendars and the picks without scrolling.
        .frame(minHeight: Self.minHeight)
        #endif
    }

    @ViewBuilder private var fields: some View {
        TextField("Name", text: $draft.name)
        Picker("Symbol", selection: $draft.symbolName) {
            ForEach(Self.symbols, id: \.1) { title, symbolName in
                Label(title, systemImage: symbolName).tag(Optional(symbolName))
            }
        }
        CalendarToggles(calendars: model.calendars, selection: $draft.calendarIDs)
        Section {
            CalendarPicker(
                title: "Calendar",
                calendars: model.calendars,
                isForReminders: false,
                selection: $draft.newEventCalendarID,
                noneTitle: "As in Everything"
            )
            CalendarPicker(
                title: "Reminder List",
                calendars: model.calendars,
                isForReminders: true,
                selection: $draft.newReminderListID,
                noneTitle: "As in Everything"
            )
        } header: {
            Text("New Entries")
        } footer: {
            Text("Where a new event or reminder starts while this set is shown, also as a Focus filter.")
        }
        if model.sets.contains(where: { $0.id == draft.id }) {
            deleteButton
        }
    }

    private var deleteButton: some View {
        Button("Delete Set", role: .destructive) { confirmsDelete = true }
            .confirmationDialog("Delete this set?", isPresented: $confirmsDelete) {
                Button("Delete Set", role: .destructive) {
                    model.deleteSet(draft.id)
                    dismiss()
                }
            } message: {
                Text("Your calendars and events stay as they are.")
            }
    }

    internal init(model: DayModel, set: CalendarSet) {
        self.model = model
        _draft = State(initialValue: set)
    }
}

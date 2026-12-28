#if os(macOS)
import PlannerCore
import SwiftUI

/// Form for a new or an existing mirror rule: every property of `MirrorRule` but its switch, and Delete.
internal struct MirrorRuleEditor: View {
    private static let dayRange = 0...365
    private static let width: CGFloat = 620
    private static let height: CGFloat = 820

    internal let model: DayModel
    @Environment(\.dismiss)
    private var dismiss
    @State private var draft: MirrorRule
    @State private var confirmsDelete = false

    /// The target as the picker takes it. A calendar picked as the target stops being a source.
    private var target: Binding<String?> {
        Binding {
            draft.targetCalendarID.isEmpty ? nil : draft.targetCalendarID
        } set: { calendarID in
            draft.targetCalendarID = calendarID ?? ""
            draft.sourceCalendarIDs.removeAll { $0 == calendarID }
        }
    }

    /// The sources as the switches take them; kept in the order of the calendars.
    private var sources: Binding<Set<String>> {
        Binding {
            Set(draft.sourceCalendarIDs)
        } set: { calendarIDs in
            draft.sourceCalendarIDs = model.calendars.map(\.id).filter(calendarIDs.contains)
        }
    }

    internal var body: some View {
        NavigationStack {
            Form { fields }
                .formStyle(.grouped)
                .navigationTitle("Mirror Rule")
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Cancel", role: .cancel) { dismiss() }
                    }
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Save") {
                            draft.name = draft.name.trimmingCharacters(in: .whitespacesAndNewlines)
                            model.save(draft)
                            dismiss()
                        }
                        .disabled(!draft.isComplete(calendars: model.calendars))
                    }
                }
        }
        .frame(width: Self.width, height: Self.height)
        .presentationSizing(.fitted)
    }

    @ViewBuilder private var fields: some View {
        Section {
            TextField("Name", text: $draft.name)
            CalendarPicker(title: "Copy Into", calendars: model.calendars, isForReminders: false, selection: target)
        }
        CalendarToggles(
            calendars: model.calendars.filter { !$0.isReminderList && $0.id != draft.targetCalendarID },
            titlePrefix: "Copy From ",
            selection: sources
        )
        Section {
            Toggle("Title", isOn: copies(.title))
            if !draft.fields.contains(.title) {
                TextField("Title of the Copies", text: $draft.placeholderTitle)
            }
            Toggle("Location", isOn: copies(.location))
            Toggle("Notes", isOn: copies(.notes))
        } header: {
            Text("Details the Copies Carry")
        } footer: {
            Text("The time is always copied. Attendees never are.")
        }
        Section {
            Toggle("All-Day Events", isOn: $draft.includesAllDay)
            Toggle("Events That Do Not Block Time", isOn: $draft.includesFree)
        } header: {
            Text("Events to Copy")
        } footer: {
            Text("Events that do not block time are the free, tentative and declined ones.")
        }
        Section {
            Stepper("Days back: \(draft.daysBack)", value: $draft.daysBack, in: Self.dayRange)
            Stepper("Days ahead: \(draft.daysAhead)", value: $draft.daysAhead, in: Self.dayRange)
        } header: {
            Text("Window Around Today")
        }
        if model.mirrorRules.contains(where: { $0.id == draft.id }) {
            deleteButton
        }
    }

    private var deleteButton: some View {
        Button("Delete Rule", role: .destructive) { confirmsDelete = true }
            .confirmationDialog("Delete this rule?", isPresented: $confirmsDelete) {
                Button("Delete Rule", role: .destructive) {
                    model.deleteMirrorRule(draft.id)
                    dismiss()
                }
            } message: {
                Text("The copies it already made stay in the target calendar.")
            }
    }

    internal init(model: DayModel, rule: MirrorRule) {
        self.model = model
        _draft = State(initialValue: rule)
    }

    private func copies(_ field: MirrorRule.Field) -> Binding<Bool> {
        Binding {
            draft.fields.contains(field)
        } set: { isOn in
            if isOn {
                draft.fields.insert(field)
            } else {
                draft.fields.remove(field)
            }
        }
    }
}
#endif

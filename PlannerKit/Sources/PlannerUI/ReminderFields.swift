import PlannerCore
import SwiftUI

/// The rows of a reminder below its title, each edited in place. Shared by creating and editing.
internal struct ReminderFields: View {
    @Binding internal var draft: ReminderDraft
    internal let model: DayModel
    /// Whether the host lists the mentioned reminders itself, see `NotesField`.
    internal var hidesMentions = false

    private var hasDay: Binding<Bool> {
        Binding { draft.dueDay != nil } set: { draft.dueDay = $0 ? model.day : nil }
    }

    private var hasTime: Binding<Bool> {
        Binding { draft.dueTime != nil } set: { draft.dueTime = $0 ? .now : nil }
    }

    /// The notes without their tag line, which `TagsField` shows; typing in them keeps the tags.
    private var notes: Binding<String> {
        Binding {
            ReminderTags.hidingTags(in: draft.notes)
        } set: { shown in
            draft.notes = ReminderTags.notes(draft.notes, showing: shown)
        }
    }

    internal var body: some View {
        CalendarPicker(title: "List", calendars: model.calendars, isForReminders: true, selection: $draft.listID)
        Toggle("Date", isOn: hasDay)
        if let dueDay = draft.dueDay {
            DatePicker("Due", selection: Binding { dueDay } set: { draft.dueDay = $0 }, displayedComponents: .date)
            Toggle("Time", isOn: hasTime)
            if let dueTime = draft.dueTime {
                DatePicker(
                    "At",
                    selection: Binding { dueTime } set: { draft.dueTime = $0 },
                    displayedComponents: .hourAndMinute
                )
            }
            RepeatRows(repeats: $draft.repeats, end: $draft.repeatEnd, start: dueDay)
        }
        // No alert rows: Reminders keeps one alert at the due time, and saving moves it with that time.
        Picker("Priority", selection: $draft.priority) {
            ForEach(ReminderDraft.Priority.choices, id: \.self) { choice in
                Text(choice.title)
                    .tag(choice)
            }
        }
        // URL and notes without a box, as the title; the notes grow with their text.
        TextField("URL", text: $draft.link, prompt: Text("Add URL"))
            .textFieldStyle(.plain)
            .autocorrectionDisabled()
        TagsField(notes: $draft.notes)
        NotesField(text: notes, hidesMentions: hidesMentions)
    }
}

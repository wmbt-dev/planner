import PlannerCore
import SwiftUI

/// The rows of a reminder below its title, each edited in place. Shared by creating and editing.
internal struct ReminderFields: View {
    @Binding internal var draft: ReminderDraft
    internal let model: DayModel
    /// Whether the host lists the mentioned reminders itself, see `NotesField`.
    internal var hidesMentions = false
    /// The tags as they are being typed; the notes hold them without the space or comma typed last.
    @State private var typedTags: String?
    @FocusState private var editsTags: Bool

    private var hasDay: Binding<Bool> {
        Binding { draft.dueDay != nil } set: { draft.dueDay = $0 ? model.day : nil }
    }

    private var hasTime: Binding<Bool> {
        Binding { draft.dueTime != nil } set: { draft.dueTime = $0 ? .now : nil }
    }

    /// The tags of the notes, see `ReminderTags`: typing here rewrites their line there.
    private var tags: Binding<String> {
        Binding {
            typedTags ?? ReminderTags.tags(in: draft.notes).map { "#\($0)" }.joined(separator: " ")
        } set: { typed in
            guard typed != tags.wrappedValue else {
                return
            }
            typedTags = editsTags ? typed : nil
            draft.notes = ReminderTags.setting(ReminderTags.words(in: typed), in: draft.notes)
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
        TextField("Tags", text: tags, prompt: Text("Add Tags"))
            .textFieldStyle(.plain)
            .autocorrectionDisabled()
            .focused($editsTags)
            .onChange(of: editsTags) { typedTags = nil }
        NotesField(text: $draft.notes, hidesMentions: hidesMentions)
    }
}

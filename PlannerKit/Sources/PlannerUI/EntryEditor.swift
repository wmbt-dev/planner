import PlannerCore
import SwiftUI

/// The editor for a new entry, shown in a popover: a title, a switch between event and reminder, the rows of
/// that kind, and one button that saves it to the calendar.
internal struct EntryEditor: View {
    private static let width = 420.0
    private static let idealHeight = 560.0

    internal let model: DayModel
    @Environment(\.dismiss)
    private var dismiss
    @State private var kind: TimelineEntry.Kind
    @State private var event: EventDraft
    @State private var reminder: ReminderDraft
    @State private var failure: String?
    @State private var isSaving = false
    /// The title as the user last typed it. With an API key a language model reads it as a whole entry
    /// ("Lunch with Mira tomorrow 1pm") and the form follows; `nil` until they type.
    @State private var typed: String?
    /// The title read in `typed`, which replaces it once the user moves on to the fields.
    @State private var readTitle: String?
    /// What could not be read in the title, or why it was not read.
    @State private var readNote: String?
    /// The words `readTitle` was read in.
    @State private var readFrom: String?
    /// What else the words asked for; it is added with the entry in the form.
    @State private var extras: [ParsedEntry] = []
    @State private var isReading = false
    /// Reading goes on only while the title has the focus: elsewhere the user is setting the details by hand.
    @FocusState private var isTitling: Bool

    private var title: Binding<String> {
        kind == .event ? $event.title : $reminder.title
    }

    private var draft: EntryDraft {
        kind == .event ? .event(event) : .reminder(reminder)
    }

    /// Switching keeps both drafts, and takes what the two kinds share along.
    private var kindSwitch: Binding<TimelineEntry.Kind> {
        Binding {
            kind
        } set: { newKind in
            guard newKind != kind else {
                return
            }
            switch newKind {
            case .event:
                event.adopt(reminder)

            case .reminder:
                reminder.adopt(event)
            }
            kind = newKind
        }
    }

    internal var body: some View {
        EntryForm(scrolls: false) {
            header
        } rows: {
            switch kind {
            case .event:
                EventFields(draft: $event, model: model)

            case .reminder:
                ReminderFields(draft: $reminder, model: model)
            }
        } footer: {
            footer
        }
        // The "+" button is styled by its bar; its styles must not reach the editor.
        .buttonBorderShape(.automatic)
        .controlSize(.regular)
        .labelStyle(.automatic)
        #if os(macOS)
        .frame(width: Self.width)
        #else
        .frame(idealWidth: Self.width, idealHeight: Self.idealHeight)
        #endif
        // Again when the calendars change under the open editor; one that still takes changes stays picked.
        .task(id: model.calendars) {
            event = await model.withCalendar(event)
            reminder = await model.withList(reminder)
        }
    }

    @ViewBuilder private var header: some View {
        HStack {
            TextField("Title", text: title, prompt: Text(kind == .event ? "New Event" : "New Reminder"))
                .font(.title3.bold())
                .textFieldStyle(.plain)
                .focused($isTitling)
                .onAppear { isTitling = true }
                .onChange(of: title.wrappedValue) { _, text in
                    // Only what is typed in the field: not a title that was read, and not the other kind's.
                    if isTitling, model.readsText, text != readTitle {
                        typed = text
                    }
                }
                .onChange(of: isTitling) { useReadTitle() }
                .onSubmit {
                    Task { await save() }
                }
                .task(id: isTitling ? typed : nil) { await read() }
            if isReading {
                WombatThinking()
            }
            Picker("Kind", selection: kindSwitch) {
                Label("Event", systemImage: "calendar")
                    .tag(TimelineEntry.Kind.event)
                Label("Reminder", systemImage: "checklist")
                    .tag(TimelineEntry.Kind.reminder)
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            // The names stay for VoiceOver and as tooltips.
            .labelStyle(.iconOnly)
            .fixedSize()
        }
        Group {
            if let readNote {
                Text(readNote)
            }
            ForEach(extras, id: \.self) { extra in
                Text("Also: \(extra.draft.summary)")
            }
        }
        .font(.caption)
        .foregroundStyle(.secondary)
    }

    @ViewBuilder private var footer: some View {
        if let failure {
            Label(failure, systemImage: "exclamationmark.triangle")
                .foregroundStyle(.red)
        }
        HStack {
            Button("Cancel", role: .cancel) { dismiss() }
                .buttonStyle(.bordered)
            Spacer()
            Button(extras.isEmpty ? kind == .event ? "Add Event" : "Add Reminder" : "Add \(extras.count + 1) Entries") {
                Task { await save() }
            }
            .buttonStyle(.borderedProminent)
            .keyboardShortcut(.defaultAction)
            .disabled(!draft.isValid || isSaving)
        }
    }

    /// Opens on `draft`; the other kind starts empty on the day on screen.
    internal init(model: DayModel, draft: EntryDraft) {
        self.model = model
        var newEvent = EventDraft(day: model.day, now: .now, calendar: .current)
        var newReminder = ReminderDraft(dueDay: model.day)
        switch draft {
        case .event(let given):
            newEvent = given

        case .reminder(let given):
            newReminder = given
        }
        _kind = State(initialValue: draft.kind)
        _event = State(initialValue: newEvent)
        _reminder = State(initialValue: newReminder)
    }

    /// Fills the form with what the typed title says, once the typing has paused. The field keeps the
    /// user's words until they leave it.
    private func read() async {
        guard isTitling, let typed else {
            isReading = false
            return
        }
        isReading = true
        let result = await model.liveEntries(fromText: typed, slot: nil)
        guard !Task.isCancelled else {
            return
        }
        isReading = false
        await apply(result, from: typed)
    }

    /// Puts the first entry read in `typed` into the form and keeps the others to add with it.
    private func apply(_ result: Result<[ParsedEntry], any Error>?, from typed: String) async {
        switch result {
        case let .success(entries):
            guard let entry = entries.first else {
                return
            }
            readFrom = typed
            extras = Array(entries.dropFirst())
            readNote = entry.note
            readTitle = entry.draft.title
            switch entry.draft {
            case .event(var read):
                read.title = typed
                // Without a date in the words, the times already in the form stay.
                if entry.problems.contains(.noDate) {
                    (read.isAllDay, read.start, read.end) = (event.isAllDay, event.start, event.end)
                    readNote = nil
                }
                event = await model.withCalendar(read)

            case .reminder(var read):
                read.title = typed
                reminder = await model.withList(read)
            }
            kind = entry.draft.kind

        case let .failure(error):
            readNote = error.localizedDescription

        case nil:
            break
        }
    }

    /// Once the user leaves the title, or saves, the title that was read takes the place of their words.
    private func useReadTitle() {
        if !isTitling || isSaving, let readTitle, title.wrappedValue == typed {
            title.wrappedValue = readTitle
        }
    }

    /// Closes the editor when the entry is saved; otherwise shows why not and keeps what the user typed.
    private func save() async {
        guard !isSaving, draft.isValid else {
            return
        }
        isSaving = true
        defer { isSaving = false }
        // Return can come before the pause in the typing is over: the words are read first.
        if isTitling, model.readsText, let typed, typed != readFrom {
            isReading = true
            let result: Result<[ParsedEntry], any Error>
            do {
                result = .success(try await model.entries(fromText: typed, slot: nil))
            } catch {
                result = .failure(error)
            }
            isReading = false
            await apply(result, from: typed)
            guard readFrom == typed else {
                return
            }
        }
        useReadTitle()
        do {
            try await model.save(draft, over: nil, span: .thisEvent)
            try await model.add(extras)
            dismiss()
        } catch {
            failure = error.localizedDescription
        }
    }
}

#Preview {
    EntryEditor(model: DayModel(), draft: .reminder(ReminderDraft(dueDay: .now)))
}

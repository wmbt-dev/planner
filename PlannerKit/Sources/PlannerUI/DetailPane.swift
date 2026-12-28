import PlannerCore
import SwiftUI

/// Details of the selected entry, each field edited in place: title, Join, the rows of an event or a reminder,
/// the reminders its notes mention, the invitees, then Hide, Mute and Delete. Changes are saved when the pane
/// closes, unless Escape closed it. Read-only when the calendar does not accept changes.
internal struct DetailPane: View {
    private static let actionSpacing = 14.0

    internal let model: DayModel
    internal let entry: TimelineEntry
    /// In a popover the pane takes the height of its rows; in the panel it scrolls.
    internal var isInPopover = false
    @Environment(\.openURL)
    private var openURL
    /// The entry as the calendar has it.
    @State private var loaded: EntryDetails?
    /// The fields as the user has them; differs from `loaded` until saved.
    @State private var draft: EntryDraft?
    /// Escape closed the pane: its changes are dropped.
    @State private var isCancelled = false
    /// Of a merged duplicate, the calendar whose copy the user picked to see and edit.
    @State private var pickedCalendarID: String?
    /// The place the saved location of the event resolved to, if any.
    @State private var place: MapPlace?

    /// The calendar whose copy is shown: the one picked, else the one with an invitation to answer; `nil`
    /// means the first.
    private var copyCalendarID: String? {
        pickedCalendarID ?? entry.answerCalendarID
    }

    private var sources: [CalendarInfo] {
        // In the entry's order: its first calendar is the copy it is named after.
        entry.calendarIDs.compactMap { id in model.calendars.first { $0.id == id } }
    }

    /// The entry behind the pane: of a merged duplicate, the copy in the calendar the switch picked.
    private var target: TimelineEntry {
        copyCalendarID.map(entry.copy(in:)) ?? entry
    }

    private var isEditable: Bool {
        loaded?.isEditable ?? false
    }

    private var isEdited: Bool {
        draft != nil && draft != loaded?.draft
    }

    private var title: Binding<String> {
        Binding { draft?.title ?? entry.title } set: { draft?.title = $0 }
    }

    internal var body: some View {
        EntryForm(scrolls: !isInPopover) {
            header
        } rows: {
            rows
                .disabled(!isEditable)
            // Not disabled with the rows: a mention opens its reminder from a read-only event too.
            ForEach(ReminderMention.ids(in: draft?.notes ?? ""), id: \.self) { id in
                ReminderMentionRow(id: id, model: model)
            }
            // Kept by the app, so also for an event of a calendar that takes no changes.
            if place != nil, case .event(let event) = loaded?.draft {
                TravelPlanRow(entryID: TravelPlan.id(of: target), start: event.start, isAllDay: event.isAllDay)
            }
        } footer: {
            if let place, case .event(let event) = loaded?.draft {
                EventMap(
                    place: place,
                    entryID: TravelPlan.id(of: target),
                    start: event.start,
                    isAllDay: event.isAllDay,
                    previous: TravelPlan.previousLocation(
                        before: event.start,
                        among: model.visible(on: event.start),
                        not: target.id
                    )
                )
            }
            people
            // One row of symbols at the trailing edge; each says what it does on hover.
            HStack(spacing: Self.actionSpacing) {
                Spacer()
                actions
            }
            .labelStyle(.iconOnly)
            .buttonStyle(.borderless)
            .menuStyle(.button)
            .menuIndicator(.hidden)
            .imageScale(.large)
        }
        // The same light surface as the sidebar.
        .scrollContentBackground(.hidden)
        .background(.background.opacity(DaySidebar.backgroundOpacity), ignoresSafeAreaEdges: .all)
        // Again after every reload, to show what a save or another device changed.
        .task(id: "\(model.reloads) \(copyCalendarID ?? "")") { await load() }
        #if os(macOS)
        .onExitCommand(perform: cancel)
        // Backspace, unless a field is being typed in; the user is asked before anything goes.
        .onDeleteCommand {
            Task { await model.delete(entry.id) }
        }
        #endif
        .onKeyPress(.escape) {
            cancel()
            return .handled
        }
        // A click elsewhere, the close button or another entry: what was changed is saved.
        .onDisappear {
            if !isCancelled, isEdited, let draft, draft.isValid {
                model.saveOnClose(draft, over: target, isRepeating: loaded?.isRepeating ?? false)
            }
        }
    }

    @ViewBuilder private var header: some View {
        HStack(alignment: .top) {
            TextField("Title", text: title, axis: .vertical)
                .font(.title3.bold())
                .textFieldStyle(.plain)
                .disabled(!isEditable)
                .accessibilityAddTraits(.isHeader)
            Button(role: .close) { model.selectedEntryID = nil }
                .labelStyle(.iconOnly)
                .buttonStyle(.bordered)
                .buttonBorderShape(.circle)
                .tint(.secondary)
        }
        if sources.count > 1 {
            // A merged duplicate: pick the calendar whose copy to see and edit.
            Picker("Calendar", selection: Binding { copyCalendarID ?? sources.first?.id } set: { newID in
                pickedCalendarID = newID
                // The other copy has its own fields; unsaved changes to this one do not carry over.
                draft = nil
                loaded = nil
            }) {
                ForEach(sources) { source in
                    Label {
                        // Calendars of different accounts often share a name.
                        Text(sources.contains { $0.name == source.name && $0.id != source.id }
                            ? "\(source.name) (\(source.accountName))"
                            : source.name)
                    } icon: {
                        Image(systemName: "circle.fill")
                            .symbolRenderingMode(.palette)
                            .foregroundStyle(Color(hex: source.colorHex))
                            .accessibilityHidden(true)
                    }
                    .tag(Optional(source.id))
                }
            }
            .pickerStyle(.menu)
            .labelsHidden()
            .buttonSizing(.flexible)
        }
        if let joinService = entry.joinService {
            Button {
                entry.callURL.map { openURL($0) }
            } label: {
                Text("Join \(joinService)")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
        }
    }

    @ViewBuilder private var rows: some View {
        switch draft {
        case .event(let event):
            EventFields(draft: Binding { event } set: { draft = .event($0) }, model: model, hidesMentions: true)

        case .reminder(let reminder):
            ReminderFields(
                draft: Binding { reminder } set: { draft = .reminder($0) },
                model: model,
                hidesMentions: true
            )

        case nil:
            ProgressView()
                .frame(maxWidth: .infinity)
        }
    }

    /// What EventKit only lets read: who organises, who is invited and what they and the user answered.
    @ViewBuilder private var people: some View {
        if let organizer = loaded?.organizer {
            LabeledContent("Organiser", value: organizer)
        }
        if let invitees = loaded?.invitees, !invitees.isEmpty {
            DisclosureGroup {
                ForEach(invitees) { invitee in
                    // One line each, the status as a symbol in front as in Calendar; its name is in the tooltip.
                    Label {
                        Text(invitee.name)
                    } icon: {
                        Image(systemName: Self.symbol(of: invitee.status))
                            .symbolRenderingMode(.monochrome)
                            .foregroundStyle(Self.color(of: invitee.status))
                    }
                        .lineLimit(1)
                        .truncationMode(.middle)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .help(invitee.status.title)
                        .accessibilityLabel("\(invitee.name), \(invitee.status.title)")
                }
            } label: {
                Text("^[\(invitees.count) invitee](inflect: true)")
            }
        }
        if let status = loaded?.myStatus {
            LabeledContent("My Status", value: status.title)
            if status == .pending {
                InvitationAnswer(model: model, entry: target)
            }
        }
        if loaded?.isEditable == false {
            Label("This calendar does not accept changes.", systemImage: "lock")
                .foregroundStyle(.secondary)
        }
    }

    @ViewBuilder private var actions: some View {
        // Hiding is for the timeline; the Reminders view lists every reminder.
        if model.reminderRow(entry.id) == nil {
            Button(entry.isHidden ? "Unhide" : "Hide", systemImage: entry.isHidden ? "eye" : "eye.slash") {
                model.setHidden(!entry.isHidden, for: entry.id)
            }
            .help(entry.isHidden ? "Unhide" : "Hide")
        }
        MuteButtons(entry: entry, model: model)
        if isEditable {
            Button("Delete", systemImage: "trash", role: .destructive) {
                model.deleting = (target, loaded?.isRepeating ?? false)
            }
            .help("Delete")
        }
    }

    private static func symbol(of status: EntryDetails.Status) -> String {
        switch status {
        case .accepted:
            "checkmark.circle.fill"

        case .declined:
            "xmark.circle.fill"

        case .tentative:
            "questionmark.circle.fill"

        case .delegated, .pending, .unknown:
            "circle"
        }
    }

    private static func color(of status: EntryDetails.Status) -> Color {
        switch status {
        case .accepted:
            .green

        case .declined:
            .red

        case .tentative:
            .orange

        case .delegated, .pending, .unknown:
            .secondary
        }
    }

    /// Reads the entry from the calendar. What the user has changed and not saved stays.
    private func load() async {
        let details = await model.details(of: target)
        if !isEdited {
            draft = details.draft
        }
        loaded = details
        // The location as saved, not as typed: the map is not searched on every key.
        if case .event(let event) = details.draft {
            place = await Travel.place(for: event.location)
        } else {
            place = nil
        }
    }

    private func cancel() {
        isCancelled = true
        model.selectedEntryID = nil
    }
}

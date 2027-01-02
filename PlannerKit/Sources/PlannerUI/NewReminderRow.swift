import PlannerCore
import SwiftUI

/// A title field above the reminders of a page of the Reminders view: Return adds a reminder to that page.
/// Absent on the page of a list that accepts no changes.
internal struct NewReminderRow: View {
    private static let spacing = 8.0
    // As far in as the checkboxes of the rows under it: the margin of `ReminderList` and the padding of a row,
    // and on the Mac the inset the system's list adds to its rows.
    #if os(macOS)
    private static let horizontalPadding = 32.0
    #else
    private static let horizontalPadding = 24.0
    #endif

    private static let topPadding = 20.0

    internal let model: DayModel
    internal let scope: ReminderScope
    @State private var title = ""
    @State private var showsEditor = false
    @FocusState private var isFocused: Bool

    private var canAdd: Bool {
        guard case let .list(listID) = scope else {
            return true
        }
        return ReminderDraft.lists(in: model.calendars).contains { $0.id == listID }
    }

    private var detailsButton: some View {
        Button("Details", systemImage: "info.circle") { showsEditor = true }
            .labelStyle(.iconOnly)
            .buttonStyle(.plain)
            .foregroundStyle(.secondary)
            .help("Set all details of the new reminder")
            .popover(isPresented: $showsEditor) {
                EntryEditor(
                    model: model,
                    draft: .reminder(ReminderDraft(title: title, in: scope, today: .now, calendar: .current))
                )
            }
            .onChange(of: showsEditor) { _, isShown in
                // Added or given up in the editor: the row starts again.
                if !isShown {
                    title = ""
                }
            }
    }

    internal var body: some View {
        if canAdd {
            HStack(spacing: Self.spacing) {
                // An empty checkbox, as on the reminders under it.
                Image(systemName: "circle")
                    .foregroundStyle(.secondary)
                    .accessibilityHidden(true)
                // A field of several lines keeps the keyboard on Return, where a one-line field ends the editing.
                TextField("New Reminder", text: $title, axis: .vertical)
                    .lineLimit(1)
                    .textFieldStyle(.plain)
                    .focused($isFocused)
                    .onSubmit(add)
                    .onChange(of: model.remindersPane.newReminderAsks) { isFocused = true }
                    .onChange(of: title) {
                        if title.contains("\n") {
                            add()
                        }
                    }
                    // Tab goes on to all the details, as on the timeline grid.
                    .onKeyPress(.tab) {
                        showsEditor = true
                        return .handled
                    }
                detailsButton
            }
            .padding(.horizontal, Self.horizontalPadding)
            .padding(.top, Self.topPadding)
        }
    }

    /// Adds the reminder typed so far and empties the field for the next one, which stays focused.
    private func add() {
        let name = title.replacing("\n", with: "")
        title = ""
        if !name.allSatisfy(\.isWhitespace) {
            model.addReminder(titled: name, to: scope)
        }
        isFocused = true
    }
}

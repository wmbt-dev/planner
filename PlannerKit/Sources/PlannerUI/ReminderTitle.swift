import PlannerCore
import SwiftUI

/// The title of a reminder in the Reminders view. A click on it, in a list that accepts changes, edits it in
/// place: Return or leaving the field saves, Escape or an empty title leaves it as it was.
internal struct ReminderTitle: View {
    internal let row: ReminderSection.Row
    internal let model: DayModel
    /// What is typed over the title; `nil` while it is not edited.
    @State private var typed: String?
    /// The title the field opened with: what is typed is compared with it, not with one that came in meanwhile.
    @State private var opened = ""
    @FocusState private var isFocused: Bool

    private var canEdit: Bool {
        ReminderDraft.lists(in: model.calendars).contains { $0.id == row.item.calendarID }
    }

    private var label: some View {
        // As the rows of the index of pages.
        Text(row.item.title)
            .fontWeight(.medium)
            .lineLimit(1)
    }

    internal var body: some View {
        if let typed {
            TextField("Title", text: Binding { typed } set: { self.typed = $0 })
                .textFieldStyle(.plain)
                .fontWeight(.medium)
                .focused($isFocused)
                .onAppear { isFocused = true }
                .onSubmit(save)
                .onChange(of: isFocused) {
                    if !isFocused {
                        save()
                    }
                }
                #if os(macOS)
                // A text field takes Escape for itself on the Mac.
                .onExitCommand { self.typed = nil }
                #endif
                .onKeyPress(.escape) {
                    self.typed = nil
                    return .handled
                }
        } else if canEdit {
            label
                #if os(macOS)
                // The text pointer on the text a click edits, and nowhere else.
                .pointerStyle(.horizontalText)
                #endif
                // On the text only: the rest of the row still opens the details, and the row still drags.
                .onTapGesture {
                    opened = row.item.title
                    typed = opened
                }
                .accessibilityAddTraits(.isButton)
        } else {
            // A click goes through to the selection behind the row.
            label.allowsHitTesting(false)
        }
    }

    private func save() {
        guard let typed else {
            return
        }
        self.typed = nil
        if let title = ReminderItem.title(typed: typed, over: opened) {
            model.rename(row.id, to: title)
        }
    }
}

import PlannerCore
import SwiftUI

/// The "+" button: opens the editor for a new entry in a popover, which is a sheet on iPhone. While a list of
/// reminders is open it puts the cursor in that list's field for a new reminder instead.
/// The commands New Event and New Reminder open the same popover, through `DayModel.newEntry`.
internal struct AddMenu: View {
    internal let model: DayModel
    /// The draft the open editor started with. Kept while the popover closes, so that it does not empty on the way.
    @State private var shown: EntryDraft?
    /// Written by `RemindersMenu`.
    @AppStorage("remindersPages")
    private var showsPages = false

    private var isOpen: Binding<Bool> {
        Binding {
            model.newEntry != nil
        } set: { isOpen in
            if !isOpen {
                model.newEntry = nil
            }
        }
    }

    internal var body: some View {
        Button("New", systemImage: "plus") {
            // Over an open list of reminders the button is for the next reminder: its field takes the focus.
            // shortcut: a list that accepts no changes has no field, so there the button does nothing.
            // Not over the reminders linked with an event, which have no such field.
            let pane = model.remindersPane
            if pane.isShown, pane.linked == nil, !showsPages || pane.scope != nil {
                model.remindersPane.newReminderAsks += 1
            } else {
                model.startNew(.event)
            }
        }
            .popover(isPresented: isOpen) {
                // The model's draft first: `shown` is set a moment after the popover opens, and a popover that
                // opens empty stays an empty dot.
                if let draft = model.newEntry ?? shown {
                    EntryEditor(model: model, draft: draft)
                        // A command can ask for the other kind while the popover is open.
                        .id(draft)
                }
            }
            .onChange(of: model.newEntry, initial: true) { _, draft in
                if let draft {
                    shown = draft
                }
            }
    }
}

import PlannerCore
import SwiftUI

/// The notes of an entry: formatted until clicked, then their source as plain text. With `hidesMentions` the
/// formatted notes leave out the lines that mention a reminder: the details show those as the reminders, see
/// `ReminderMentionRow`.
///
/// The source is written only by typing, so a note that was not edited is saved as it was.
internal struct NotesField: View {
    @Binding internal var text: String
    internal var hidesMentions = false

    @State private var isEditing = false
    @State private var selection: TextSelection?
    @FocusState private var isFocused: Bool

    internal var body: some View {
        if isEditing || text.isEmpty {
            TextField("Notes", text: $text, selection: $selection, prompt: Text("Add Notes"), axis: .vertical)
                .textFieldStyle(.plain)
                .focused($isFocused)
                .onChange(of: isFocused) { isEditing = isFocused }
                .onKeyPress(.return, phases: .down) { press in
                    guard press.modifiers.contains(.shift) else {
                        return .ignored
                    }
                    breakLine()
                    return .handled
                }
        } else {
            // shortcut: parsed on every body pass, cache it if long notes make the pane lag.
            let shown = hidesMentions ? ReminderMention.hidingMentions(in: text) : text
            Group {
                if shown.isEmpty {
                    // Nothing but mentions: still something to click to write notes.
                    Text("Add Notes")
                        .foregroundStyle(.tertiary)
                } else {
                    FormattedNoteView(note: FormattedNote(shown))
                }
            }
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(.rect)
                .onTapGesture(perform: edit)
                .accessibilityAddTraits(.isButton)
                .accessibilityHint("Edits the notes")
        }
    }

    /// Shift-Return: a new line at the cursor, where plain Return ends the field.
    private func breakLine() {
        guard case let .selection(range) = selection?.indices else {
            text.append("\n")
            return
        }
        // A local copy: the binding does not read back what was just written.
        var broken = text
        let offset = broken.distance(from: broken.startIndex, to: range.lowerBound)
        broken.replaceSubrange(range, with: "\n")
        text = broken
        selection = TextSelection(insertionPoint: broken.index(broken.startIndex, offsetBy: offset + 1))
    }

    private func edit() {
        isEditing = true
        // After the field is on screen; focus set before that is lost.
        Task { isFocused = true }
    }
}

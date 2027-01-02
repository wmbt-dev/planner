import PlannerCore
import SwiftUI

/// The tags of a reminder, see `ReminderTags`: pills in one row that scrolls sideways until clicked, then a
/// field to type them in, as `NotesField` does with the notes. Typing rewrites the tag line of the notes.
internal struct TagsField: View {
    private static let spacing = 4.0

    @Binding internal var notes: String
    /// The tags as they are being typed; the notes hold them without the space or comma typed last.
    @State private var typed: String?
    @State private var isEditing = false
    @FocusState private var isFocused: Bool

    private var text: Binding<String> {
        Binding {
            typed ?? ReminderTags.tags(in: notes).map { "#\($0)" }.joined(separator: " ")
        } set: { new in
            guard new != text.wrappedValue else {
                return
            }
            typed = isFocused ? new : nil
            notes = ReminderTags.setting(ReminderTags.words(in: new), in: notes)
        }
    }

    internal var body: some View {
        let tags = ReminderTags.tags(in: notes)
        if isEditing || tags.isEmpty {
            TextField("Tags", text: text, prompt: Text("Add Tags"))
                .textFieldStyle(.plain)
                .autocorrectionDisabled()
                .focused($isFocused)
                .onChange(of: isFocused) {
                    isEditing = isFocused
                    typed = nil
                }
        } else {
            LabeledContent("Tags") {
                ScrollView(.horizontal) {
                    HStack(spacing: Self.spacing) {
                        ForEach(tags, id: \.self) { TagPill(tag: $0) }
                    }
                }
                .scrollIndicators(.hidden)
            }
            .contentShape(.rect)
            .onTapGesture(perform: edit)
            .accessibilityAddTraits(.isButton)
            .accessibilityHint("Edits the tags")
        }
    }

    private func edit() {
        isEditing = true
        // After the field is on screen; focus set before that is lost.
        Task { isFocused = true }
    }
}

import Foundation

/// Marks underlined text in a note. Foundation has no underline attribute of its own; `PlannerUI` draws it.
public enum NoteUnderline: AttributedStringKey {
    /// Present and true on underlined text.
    public typealias Value = Bool

    /// The attribute's name.
    public static let name = "wmbt.note.underline"
}

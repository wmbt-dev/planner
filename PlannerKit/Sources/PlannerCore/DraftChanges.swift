import Foundation

/// What to write to an existing calendar item: only the fields of the draft that differ from the item as it was read.
/// Fields the user did not touch are left alone, so nothing the editor cannot show is lost on a save.
public struct DraftChanges<Draft> {
    /// The fields as the user left them.
    public let draft: Draft
    /// The draft the item gave before the user edited it, or `nil` for a new item, which gets every field.
    public let before: Draft?

    /// Compares `draft` with the item as it was.
    public init(_ draft: Draft, since before: Draft?) {
        self.draft = draft
        self.before = before
    }

    /// Hands the value at `path` to `write` when it changed, or when the item is new.
    public func apply<Value: Equatable>(_ path: KeyPath<Draft, Value>, _ write: (Value) -> Void) {
        let value = draft[keyPath: path]
        if before?[keyPath: path] != value {
            write(value)
        }
    }
}

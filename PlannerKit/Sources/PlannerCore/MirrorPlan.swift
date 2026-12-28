import Foundation

/// What one pass of a mirror rule would write, or wrote: the summary the settings show.
public struct MirrorPlan: Sendable, Hashable {
    /// One event of the target calendar that the pass touches.
    public struct Item: Sendable, Hashable, Identifiable {
        public let id: String
        /// The title the copy has in the target calendar.
        public let title: String
        public let start: Date
        public let end: Date

        /// Creates an item.
        public init(id: String, title: String, start: Date, end: Date) {
            self.id = id
            self.title = title
            self.start = start
            self.end = end
        }
    }

    /// Copies to add.
    public var creates: [Item]
    /// Copies to change, because their source changed.
    public var updates: [Item]
    /// Copies to remove, because their source is gone.
    public var deletes: [Item]

    /// Whether the pass writes nothing: the mirror is up to date.
    public var isEmpty: Bool {
        creates.isEmpty && updates.isEmpty && deletes.isEmpty
    }

    /// Creates a plan; an empty one by default.
    public init(creates: [Item] = [], updates: [Item] = [], deletes: [Item] = []) {
        self.creates = creates
        self.updates = updates
        self.deletes = deletes
    }
}

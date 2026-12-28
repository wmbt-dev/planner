import Foundation
import PlannerCore

/// A row of the agenda: a header, an entry, or the "No events" line of an item without entries.
internal struct AgendaRow: Identifiable, Equatable {
    /// Stays the same when other rows come or go.
    internal struct Key: Hashable {
        internal let day: Date
        internal let entryID: String?
        internal let isHeader: Bool
    }

    internal let item: AgendaItem
    internal let entry: TimelineEntry?
    internal let id: Key
}

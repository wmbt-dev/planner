import AppIntents
import PlannerCore

/// A calendar set as system Settings lists it for the Focus filter.
public struct CalendarSetEntity: AppEntity {
    public static let typeDisplayRepresentation: TypeDisplayRepresentation = "Calendar Set"
    public static let defaultQuery = CalendarSetQuery()

    public let id: String
    /// The name of the set.
    public let name: String
    /// SF Symbol of the set, when it has one.
    public let symbolName: String?

    public var displayRepresentation: DisplayRepresentation {
        DisplayRepresentation(title: "\(name)", image: symbolName.map { .init(systemName: $0) })
    }

    internal init(_ set: CalendarSet) {
        id = set.id
        name = set.name
        symbolName = set.symbolName
    }
}

import Foundation

/// The widget shapes the planner draws, by how much of the day fits in them.
public enum WidgetSize: Sendable, CaseIterable {
    case large
    /// The Lock Screen circle and the line by the date: a count only.
    case lockCount
    /// The Lock Screen rectangle: the next event.
    case lockRectangular
    case medium
    case small

    private static let smallRows = 2
    private static let mediumRows = 3
    private static let largeRows = 7

    /// How many entries the widget lists.
    public var rowCount: Int {
        switch self {
        case .small:
            Self.smallRows

        case .medium:
            Self.mediumRows

        case .large:
            Self.largeRows

        case .lockRectangular:
            1

        case .lockCount:
            0
        }
    }
}

import Foundation

/// Where a sideways `TimeScrollView` is, for a view beside it that has to move along.
internal struct TimeScrollPlace: Equatable {
    /// Start of the first item on screen.
    internal var first: Date
    /// Points of that item that are scrolled off the leading edge.
    internal var shift = 0.0
    /// Width of one item.
    internal var width = 0.0
}

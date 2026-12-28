import Foundation

/// A point on the map, in degrees.
public struct Coordinate: Sendable, Hashable, Codable {
    /// Steps in a degree that `rounded` keeps: a thousandth is about a hundred metres.
    private static let grid = 1_000.0

    /// Degrees north of the equator.
    public let latitude: Double
    /// Degrees east of Greenwich.
    public let longitude: Double

    /// The point to about a hundred metres: what answers are cached by, so that a device that moved a few
    /// steps does not ask again.
    public var rounded: Self {
        Self(
            latitude: (latitude * Self.grid).rounded() / Self.grid,
            longitude: (longitude * Self.grid).rounded() / Self.grid
        )
    }

    /// The point at `latitude` and `longitude`.
    public init(latitude: Double, longitude: Double) {
        self.latitude = latitude
        self.longitude = longitude
    }
}

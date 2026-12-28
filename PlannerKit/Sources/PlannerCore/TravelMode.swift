import Foundation

/// How the user gets to an event; picked in the settings.
public enum TravelMode: String, Sendable, CaseIterable, Codable {
    case car = "Car"
    case cycle = "Cycle"
    case transit = "Transit"
    case walk = "Walk"

    /// Where the user's pick is kept in the defaults.
    public static let defaultsKey = "travelMode"

    /// The name in the settings.
    public var title: String {
        switch self {
        case .car:
            "Driving"

        case .cycle:
            "Cycling"

        case .transit:
            "Transit"

        case .walk:
            "Walking"
        }
    }

    /// The SF Symbol in front of the travel time.
    public var symbolName: String {
        switch self {
        case .car:
            "car"

        case .cycle:
            "bicycle"

        case .transit:
            "tram"

        case .walk:
            "figure.walk"
        }
    }

    /// The name of the mode in an Apple Maps link.
    public var mapsName: String {
        title.lowercased()
    }

    /// The words after the duration, as in "25 min by car".
    public var phrase: String {
        switch self {
        case .car:
            "by car"

        case .cycle:
            "by bike"

        case .transit:
            "by transit"

        case .walk:
            "on foot"
        }
    }
}

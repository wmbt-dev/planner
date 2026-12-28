import Foundation

/// The place the location of an event resolved to: what the map shows.
public struct MapPlace: Sendable, Hashable, Codable {
    /// The name of the place, for its pin.
    public let name: String
    /// Where it is.
    public let coordinate: Coordinate

    /// The link that opens the place in Apple Maps.
    public var mapsLink: URL? {
        var link = URLComponents()
        link.scheme = "https"
        link.host = "maps.apple.com"
        link.path = "/"
        link.queryItems = [
            URLQueryItem(name: "q", value: name),
            URLQueryItem(name: "ll", value: "\(coordinate.latitude),\(coordinate.longitude)"),
        ]
        return link.url
    }

    /// The place called `name` at `coordinate`.
    public init(name: String, coordinate: Coordinate) {
        self.name = name
        self.coordinate = coordinate
    }

    /// What to search the map for to find `location`, the location of an event or an address as typed: its
    /// lines as one. `nil` when it is empty or holds a link, which is a call and not a place.
    public static func query(for location: String?) -> String? {
        let lines = (location ?? "")
            .components(separatedBy: .newlines)
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
        let query = lines.joined(separator: ", ")
        return query.isEmpty || query.contains("://") ? nil : query
    }

    /// The link that opens the route to the place in Apple Maps, by `mode`; from `origin`, or from where the
    /// device is when there is none.
    public func routeLink(from origin: Coordinate?, by mode: TravelMode) -> URL? {
        var link = URLComponents()
        link.scheme = "https"
        link.host = "maps.apple.com"
        link.path = "/directions"
        link.queryItems = [
            origin.map { URLQueryItem(name: "source", value: "\($0.latitude),\($0.longitude)") },
            URLQueryItem(name: "destination", value: "\(coordinate.latitude),\(coordinate.longitude)"),
            URLQueryItem(name: "mode", value: mode.mapsName),
        ]
        .compactMap(\.self)
        return link.url
    }
}

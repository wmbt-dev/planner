import Foundation

/// A place the user travels from, kept in the settings: a name and its address.
public struct SavedPlace: Sendable, Hashable, Codable, Identifiable {
    /// The user defaults key of the saved places.
    public static let defaultsKey = "travelPlaces"
    /// The user defaults key of where the way starts unless an event says otherwise: the name of a saved
    /// place, or `currentLocation`.
    public static let startKey = "travelStart"
    /// What `startKey` holds for where the device is.
    public static let currentLocation = ""

    public let id: UUID
    /// What the user calls the place, such as "Home".
    public var name: String
    /// Its address, as typed.
    public var address: String

    /// Whether the place can be picked: it has a name and an address.
    public var isUsable: Bool {
        !name.isEmpty && !address.isEmpty
    }

    /// The place called `name` at `address`.
    public init(name: String, address: String, id: UUID = UUID()) {
        self.id = id
        self.name = name
        self.address = address
    }

    /// The places saved as `data`; none when it does not read.
    public static func all(in data: Data) -> [Self] {
        (try? JSONDecoder().decode([Self].self, from: data)) ?? []
    }

    /// `places` as data to save.
    public static func data(_ places: [Self]) -> Data {
        (try? JSONEncoder().encode(places)) ?? Data()
    }
}

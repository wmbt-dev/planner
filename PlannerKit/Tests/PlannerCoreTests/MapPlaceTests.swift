import Foundation
import PlannerCore
import Testing

@Test(arguments: [
    ("Café Lumen", "Café Lumen"),
    ("  Room 4 \n", "Room 4"),
    ("Apple Park\n1 Apple Park Way\n\nUnited States", "Apple Park, 1 Apple Park Way, United States"),
    ("", nil),
    (" \n ", nil),
    ("https://zoom.us/j/1", nil),
    ("Room 4 <https://teams.microsoft.com/meet/42>", nil),
] as [(String, String?)])
internal func locationBecomesAMapQuery(location: String, expected: String?) {
    #expect(MapPlace.query(for: location) == expected)
}

@Test
internal func noLocationIsNoMapQuery() {
    #expect(MapPlace.query(for: nil) == nil)
}

@Test(arguments: [
    ("Room 4", 52.52, 13.405, "https://maps.apple.com/?q=Room%204&ll=52.52,13.405"),
    ("Café & Bar", -33.5, -70.25, "https://maps.apple.com/?q=Caf%C3%A9%20%26%20Bar&ll=-33.5,-70.25"),
])
internal func placeOpensInAppleMaps(name: String, latitude: Double, longitude: Double, expected: String) {
    let place = MapPlace(name: name, coordinate: Coordinate(latitude: latitude, longitude: longitude))

    #expect(place.mapsLink?.absoluteString == expected)
}

/// Two fixes a few steps apart share a cache entry; a few hundred metres apart they do not.
@Test(arguments: [
    (52.52004, 13.40496, 52.52, 13.405),
    (52.5204, 13.4046, 52.52, 13.405),
    (52.5206, 13.405, 52.521, 13.405),
    (-33.45678, -70.64827, -33.457, -70.648),
])
internal func coordinateRoundsToAHundredMetres(latitude: Double, longitude: Double, north: Double, east: Double) {
    #expect(
        Coordinate(latitude: latitude, longitude: longitude).rounded == Coordinate(latitude: north, longitude: east)
    )
}

@Test
internal func routeOpensInAppleMaps() {
    let place = MapPlace(name: "Room 4", coordinate: Coordinate(latitude: 48.1, longitude: 11.5))
    let home = Coordinate(latitude: 52.5, longitude: 13.4)
    let base = "https://maps.apple.com/directions?"

    #expect(
        place.routeLink(from: home, by: .car)?.absoluteString
            == base + "source=52.5,13.4&destination=48.1,11.5&mode=driving"
    )
    #expect(place.routeLink(from: nil, by: .transit)?.absoluteString == base + "destination=48.1,11.5&mode=transit")
}

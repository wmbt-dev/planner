import Foundation
import PlannerCore
import Testing

private let day = 86_400.0
private let way = 1_500.0

@Test
internal func travelCacheKeepsTodayAndDropsEarlierDays() {
    let today = Date(timeIntervalSince1970: day)
    let home = Coordinate(latitude: 52.5, longitude: 13.4)
    let office = MapPlace(name: "Office", coordinate: Coordinate(latitude: 52.52, longitude: 13.41))
    let answer = TravelCache.Answer(
        fetched: today,
        estimate: TravelEstimate(seconds: way, mode: .transit, departure: today)
    )
    let kept = TravelCache.Way(from: home, destination: office.coordinate, mode: .transit, arrival: today + 1)
    let over = TravelCache.Way(from: home, destination: office.coordinate, mode: .transit, arrival: today - 1)
    let stored = TravelCache(places: ["Office": office], ways: [kept: answer, over: answer]).encoded()

    let cache = TravelCache(data: stored, since: today)

    #expect(cache.places == ["Office": office])
    #expect(Array(cache.ways.keys) == [kept])
    #expect(cache.ways[kept]?.estimate == answer.estimate)
    #expect(TravelCache(data: Data(), since: today).ways.isEmpty)
}

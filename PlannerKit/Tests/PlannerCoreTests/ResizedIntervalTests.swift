import Foundation
import PlannerCore
import Testing

private let hour = 3_600.0
private let quarter = 900.0
private let startSeconds = 1_798_070_400.0
private let start = Date(timeIntervalSince1970: startSeconds)
private let interval = DateInterval(start: start, duration: hour)

@Test(arguments: [
    // movingStart, seconds from the start the edge is dragged to, expected start and end in seconds from the start
    (true, -hour, -hour, hour),
    (true, 2 * hour, hour - quarter, hour),
    (false, 2 * hour, 0, 2 * hour),
    (false, -hour, 0, quarter),
])
internal func aDraggedEdgeMovesAndKeepsTheMinimumLength(
    movingStart: Bool,
    dragged: Double,
    expectedStart: Double,
    expectedEnd: Double
) {
    let result = resized(interval, movingStart: movingStart, to: start + dragged, minimum: quarter)

    #expect(result == DateInterval(start: start + expectedStart, end: start + expectedEnd))
}

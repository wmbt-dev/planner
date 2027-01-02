import Foundation
import PlannerCore
import Testing

/// Thursday 24 December 2026, 00:00 UTC.
private let tickSeconds = 1_798_070_400.0
private let tick = Date(timeIntervalSince1970: tickSeconds)

/// So many seconds after the tick the reminder still shows, or not.
@Test(arguments: [
    (0.0, true),
    (0.5, true),
    (0.99, true),
    // The moment is over when the delay has passed.
    (1.0, false),
    (60.0, false),
    // A clock set back keeps it no longer than the delay either.
    (-0.5, true),
    (-60.0, false),
])
internal func tickedReminderShowsForAMoment(seconds: Double, shows: Bool) {
    #expect(JustCompleted.shows(tickedAt: tick, at: tick + seconds) == shows)
}

@Test
internal func reminderThatWasNotTickedHereDoesNotShow() {
    #expect(!JustCompleted.shows(tickedAt: nil, at: tick))
}

@Test
internal func eachTickedReminderLeavesOnItsOwnTime() {
    let ticked = ["first": tick, "second": tick + 0.5]

    #expect(JustCompleted.shown(ticked, at: tick + 0.75) == ticked)
    #expect(JustCompleted.shown(ticked, at: tick + 1.25) == ["second": tick + 0.5])
    #expect(JustCompleted.shown(ticked, at: tick + 2).isEmpty)
}

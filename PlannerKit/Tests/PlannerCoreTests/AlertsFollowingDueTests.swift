import Foundation
import PlannerCore
import Testing

private let oldSeconds = 1_798_070_400.0
private let hour = 3_600.0
private let old = Date(timeIntervalSince1970: oldSeconds)
private let new = old + hour
private let other = old - hour

@Test
internal func theAlertAtTheDueTimeFollowsItAndTheOthersStay() {
    let alerts: [EntryAlert] = [.onDate(old), .onDate(other), .before(hour)]

    let moved = alertsFollowingDue(alerts, from: old, to: new, isTimed: true)

    #expect(moved == [.onDate(new), .onDate(other), .before(hour)])
    // Nothing moved, or the due date went.
    #expect(alertsFollowingDue(alerts, from: old, to: old, isTimed: true) == alerts)
    #expect(alertsFollowingDue(alerts, from: old, to: nil, isTimed: false) == alerts)
}

@Test
internal func aReminderWithNoAlertGetsOneWithATimeOnly() {
    #expect(alertsFollowingDue([], from: nil, to: new, isTimed: true) == [.onDate(new)])
    #expect(alertsFollowingDue([], from: old, to: new, isTimed: false).isEmpty)
}

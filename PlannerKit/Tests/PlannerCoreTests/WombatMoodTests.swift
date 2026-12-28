import Foundation
import PlannerCore
import Testing

private let event = TimelineEntry(id: "event", title: "Birthday", isAllDay: true)
private let openReminder = TimelineEntry(id: "open", title: "Invoice", kind: .reminder)
private let doneReminder = TimelineEntry(id: "done", title: "Passport", kind: .reminder, isCompleted: true)

@Test(arguments: [
    ([], WombatMood.nothingPlanned),
    ([doneReminder], .allDone),
    ([doneReminder, doneReminder], .allDone),
    ([doneReminder, openReminder], nil),
    ([doneReminder, event], nil),
    ([event], nil),
] as [([TimelineEntry], WombatMood?)])
internal func picksTheMoodOfAnEmptyDay(entries: [TimelineEntry], mood: WombatMood?) {
    #expect(WombatMood.forDay(entries) == mood)
}

@Test
internal func namesADrawingForEveryMoodAndStyle() {
    let names = WombatStyle.allCases.flatMap { style in WombatMood.allCases.map { $0.imageName(in: style) } }

    #expect(Set(names) == [
        "WombatLineCalm", "WombatLineHappy", "WombatLinePuzzled",
        "WombatPixelCalm", "WombatPixelHappy", "WombatPixelPuzzled",
    ])
}

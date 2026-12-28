import Foundation
import PlannerCore
import Testing

private let calendars = [
    CalendarInfo(id: "work", name: "Work", colorHex: 0),
    CalendarInfo(id: "personal", name: "Personal", colorHex: 0),
    CalendarInfo(id: "family", name: "Family", colorHex: 0),
    CalendarInfo(id: "holidays", name: "Holidays", colorHex: 0, allowsModifications: false),
    CalendarInfo(id: "inbox", name: "Inbox", colorHex: 0, isReminderList: true),
]

private func rule(_ change: ((inout MirrorRule) -> Void)? = nil) -> MirrorRule {
    var changed = MirrorRule(
        id: "1",
        name: "Block work",
        sourceCalendarIDs: ["personal", "family"],
        targetCalendarID: "work"
    )
    change?(&changed)
    return changed
}

@Test(arguments: [
    (rule(), true),
    (rule { $0.fields = [.title]; $0.placeholderTitle = "" }, true),
    // A read-only calendar can be a source.
    (rule { $0.sourceCalendarIDs = ["holidays"] }, true),
    (rule { $0.daysBack = 0; $0.daysAhead = 0 }, true),
    (rule { $0.name = " " }, false),
    (rule { $0.sourceCalendarIDs = [] }, false),
    (rule { $0.targetCalendarID = "" }, false),
    // The target is a source, cannot be written, is a reminder list, or is gone.
    (rule { $0.targetCalendarID = "family" }, false),
    (rule { $0.targetCalendarID = "holidays" }, false),
    (rule { $0.targetCalendarID = "inbox" }, false),
    (rule { $0.targetCalendarID = "gone" }, false),
    // Copies would have no title.
    (rule { $0.placeholderTitle = " " }, false),
    (rule { $0.daysBack = -1 }, false),
    (rule { $0.daysAhead = -1 }, false),
])
internal func ruleIsCompleteOnlyWhenTheEngineCanTakeIt(rule: MirrorRule, isComplete: Bool) {
    #expect(rule.isComplete(calendars: calendars) == isComplete)
}

@Test
internal func noRuleIsCompleteWhileTheStoreReturnsNoCalendars() {
    #expect(!rule().isComplete(calendars: []))
}

@Test(arguments: [
    (rule(), "Personal, Family → Work"),
    (rule { $0.sourceCalendarIDs = ["gone"] }, "Missing calendar → Work"),
    (MirrorRule(), "No calendars → No calendar"),
])
internal func summaryNamesSourcesAndTarget(rule: MirrorRule, summary: String) {
    #expect(rule.summary(calendars: calendars) == summary)
}

@Test
internal func newRuleStartsSwitchedOff() {
    #expect(!MirrorRule().isEnabled)
}

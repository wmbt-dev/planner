import Foundation
import PlannerCore
import Testing

/// 2026-12-24 15:45 UTC.
private let todaySeconds = 1_798_127_100.0
private let today = Date(timeIntervalSince1970: todaySeconds)

/// A reminder typed into a page shows on that page: dated only where the page is about a date.
@Test(arguments: [
    (ReminderScope.today, DateComponents?.some(DateComponents(year: 2_026, month: 12, day: 24)), String?.none),
    (.upcoming, DateComponents(year: 2_026, month: 12, day: 25), nil),
    (.anytime, nil, nil),
    (.list("home"), nil, "home"),
])
internal func quickReminderTakesDateAndListFromItsPage(scope: ReminderScope, due: DateComponents?, listID: String?) {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = .gmt

    let draft = ReminderDraft(title: " Milk ", in: scope, today: today, calendar: calendar)

    #expect(draft.trimmedTitle == "Milk")
    #expect(draft.due(timeZone: .gmt) == due)
    #expect(draft.dueTime == nil)
    #expect(draft.listID == listID)
}

@Test(arguments: [("Errands", true), ("  Errands \n", true), ("", false), (" \n", false)])
internal func listDraftNeedsAName(name: String, isValid: Bool) {
    var draft = ReminderListDraft()
    draft.name = name

    #expect(draft.isValid == isValid)
    #expect(draft.trimmedName == (isValid ? "Errands" : ""))
    // Starts in one of the colours the form offers.
    #expect(ReminderListDraft.tints.map(\.hex).contains(draft.colorHex))
}

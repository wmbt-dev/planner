import PlannerCore
import Testing

@Test(arguments: [
    ("Bread", String?.some("Bread")),
    ("  Bread \n", "Bread"),
    // Nothing to save: left as it was, or emptied, which cancels.
    ("Milk", nil),
    (" Milk ", nil),
    ("", nil),
    (" \n", nil),
])
internal func aTypedTitleIsSavedOnlyWhenItChangesTheTitle(typed: String, saved: String?) {
    #expect(ReminderItem(id: "1", title: "Milk", calendarID: "home").title(typed: typed) == saved)
}

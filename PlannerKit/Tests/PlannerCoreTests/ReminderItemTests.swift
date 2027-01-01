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

/// A title Reminders holds with white space around it, opened and left as it is.
@Test
internal func anUntouchedTitleWithSpaceAroundItSavesNothing() {
    #expect(ReminderItem(id: "1", title: " Milk ", calendarID: "home").title(typed: " Milk ") == nil)
}

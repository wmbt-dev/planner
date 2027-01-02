import PlannerCore
import Testing

@Test(arguments: [
    ("Milk", "Bread", String?.some("Bread")),
    ("Milk", "  Bread \n", "Bread"),
    // Nothing to save: left as it was, or emptied, which cancels.
    ("Milk", "Milk", nil),
    ("Milk", " Milk ", nil),
    ("Milk", "", nil),
    ("Milk", " \n", nil),
    // A title Reminders holds with white space around it: untouched, or only its white space changed.
    (" Milk ", " Milk ", nil),
    (" Milk ", "  Milk  ", nil),
    (" Milk ", "Milk", nil),
    (" Milk ", " Bread ", "Bread"),
])
internal func aTypedTitleIsSavedOnlyWhenItChangesTheTitle(title: String, typed: String, saved: String?) {
    #expect(ReminderItem.title(typed: typed, over: title) == saved)
}

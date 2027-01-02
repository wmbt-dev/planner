import Foundation
import PlannerCore

/// State of the Reminders view, kept by `DayModel`.
internal struct RemindersPane {
    /// Where Show Completed of each list is kept in the defaults, by the id of the list. Not synced: a list has
    /// another id on each device.
    internal static let showsCompletedKey = "showsCompletedByList"

    /// Whether the main pane shows the Reminders view in place of the view mode.
    internal var isShown = false {
        didSet {
            // A panel opened again shows every reminder.
            if !isShown {
                linked = nil
            }
        }
    }
    /// The page the tiles layout shows; `nil`, or a list that is gone, means the first.
    internal var tileScope: ReminderScope? {
        didSet {
            if tileScope != oldValue {
                tagFilter = nil
            }
        }
    }
    /// The page the pages layout shows; `nil` is its index.
    internal var scope: ReminderScope? {
        didSet {
            if scope != oldValue {
                tagFilter = nil
            }
        }
    }
    /// The event the view is narrowed to the linked reminders of, by its title and their
    /// `ReminderItem.externalID`s; `nil` shows the pages as usual.
    internal var linked: (event: String, ids: [String])? {
        didSet { tagFilter = nil }
    }
    /// The tag a page shows only the reminders of, and that page: not kept, and gone when another page is shown.
    /// With its page, so that the other layout, which may show another page, starts without it too.
    internal var tagFilter: (scope: ReminderScope, tag: String)?
    /// Goes up when the "+" button asks for the field for a new reminder, which then takes the focus.
    internal var newReminderAsks = 0
    /// Whether the form for a list is open: a new one, or with `editedListID` that one.
    internal var isNamingList = false
    /// The ids of the lists in the order the user dragged them to, as kept in the defaults.
    internal var listOrder = UserDefaults.standard.stringArray(forKey: ReminderListOrder.defaultsKey) ?? []
    /// The symbols the user gave lists, by the id of the list, as kept in the defaults.
    internal var listSymbols = UserDefaults.standard.dictionary(forKey: ReminderListDraft.symbolsKey)?
        .compactMapValues { $0 as? String } ?? [:]
    /// Show Completed of the lists it was switched for, by the id of the list, as kept in the defaults.
    internal var showsCompleted = UserDefaults.standard.dictionary(forKey: Self.showsCompletedKey)?
        .compactMapValues { $0 as? Bool } ?? [:]
    /// The list the user is asked to confirm deleting.
    internal var deletingListID: String?
    /// The list whose reminders are being sorted into categories, see `CategorySheet`.
    internal var categorisedListID: String?
    /// The list the form changes; `nil` for a new list.
    internal var editedListID: String?
    /// Goes up with every read of the reminders that starts.
    internal var reads = 0
    /// The read `items` came from, by its number in `reads`: one that started before it is dropped.
    internal var shownRead = 0
    /// Every reminder as last read, with the ticks that are being saved.
    internal var items: [ReminderItem] = []
    /// Why the last tick or change to an entry was not saved, until the user has read it.
    internal var saveError: String?
    /// The copy of a list to the clipboard that is under way; the next one cancels it, so the last one chosen wins.
    internal var copying: Task<Void, Never>?
    /// The reminders ticked a moment ago, by id with the moment: each stays in its place until it is taken out of
    /// here, see `JustCompleted`.
    internal var ticked: [String: Date] = [:]
    /// Ids of the entries whose tick is on its way to Reminders.
    internal var saving: Set<String> = []
}

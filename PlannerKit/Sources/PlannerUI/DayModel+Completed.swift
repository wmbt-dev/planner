import Foundation

extension DayModel {
    internal static let showsCompletedKey = "showsCompletedReminders"

    /// The list whose page the Reminders view shows, in either layout; `nil` on a page that gathers from every list.
    private var shownListID: String? {
        let showsPages = UserDefaults.standard.bool(forKey: "remindersPages")
        guard remindersPane.linked == nil,
              case .list(let listID) = showsPages ? remindersPane.scope : remindersPane.tileScope,
              // Not a list that is gone or that the calendar set leaves out: the view is on another page then.
              calendars.contains(where: { $0.id == listID }), effectiveSet?.calendarIDs.contains(listID) != false else {
            return nil
        }
        return listID
    }

    /// Show Completed of the page the Reminders view shows. A list remembers its own once it is switched there;
    /// until then, and on the pages that gather from every list, it is `showsCompleted`, as on the timeline.
    internal var showsCompletedReminders: Bool {
        get {
            shownListID.flatMap { remindersPane.showsCompleted[$0] } ?? showsCompleted
        }
        set {
            guard let shownListID else {
                showsCompleted = newValue
                return
            }
            remindersPane.showsCompleted[shownListID] = newValue
            UserDefaults.standard.set(remindersPane.showsCompleted, forKey: RemindersPane.showsCompletedKey)
        }
    }

    /// Whether reminders that are ticked in Reminders show, struck through, on their due day.
    /// Remembered across launches; a plain default and not a stored property, changing it reloads the days.
    public var showsCompleted: Bool {
        get {
            UserDefaults.standard.bool(forKey: Self.showsCompletedKey)
        }
        set {
            UserDefaults.standard.set(newValue, forKey: Self.showsCompletedKey)
            if !newValue {
                // Off the screen at once; the reload that follows reads the days again in the background.
                days = days.mapValues { $0.filter { !$0.isCompleted } }
            }
            reload()
        }
    }

    /// Asks the accounts for what is new, then reads everything again. The system syncs by itself too; this is
    /// for when the user does not want to wait for it.
    public func refresh() {
        Task {
            await store?.refreshSources()
            reload()
        }
    }
}

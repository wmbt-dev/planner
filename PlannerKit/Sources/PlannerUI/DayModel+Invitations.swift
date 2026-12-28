import CalendarStore
import Foundation
import PlannerCore

extension DayModel {
    /// The unanswered invitations that the active set and the hidden toggle let through.
    internal var shownInvitations: [PendingInvitation] {
        invitations.filter { invitation in
            let entries = saved.markingHidden([invitation.entry])
            return effectiveSet.map { !visibleEntries(entries, in: $0, showsHidden: showsHidden).isEmpty } ?? true
        }
    }

    /// The fixture entries of the day on screen that are unanswered invitations.
    internal var fixtureInvitations: [PendingInvitation] {
        Fixtures.entries(on: day).filter(\.needsAnswer).map { entry in
            PendingInvitation(entry: entry, start: entry.interval?.start ?? day)
        }
    }

    /// Reads the unanswered invitations of the year ahead. After the days on screen: it reads every event of the year.
    internal func loadInvitations(from store: EventKitStore) async {
        let started = reloads
        let found = await store.pendingInvitations(from: .now)
        if started == reloads, !Task.isCancelled {
            change(\.invitations, to: found)
        }
    }

    /// Goes to the day of an invitation and opens its details, where it is answered.
    internal func open(_ invitation: PendingInvitation) {
        show(invitation.start)
        let start = Calendar.current.startOfDay(for: invitation.start)
        if days[start] == nil {
            // The day is not read yet: with the entry in it the details open now, not after the read, which a
            // selection of an entry that is not there would not survive.
            days[start] = [invitation.entry]
        }
        edit(invitation.entry.id)
    }

    /// The link that opens `entry` in Calendar; `nil` for fixtures and for an event the calendar lost.
    internal func calendarAppURL(of entry: TimelineEntry) async -> URL? {
        showsRealData ? await store?.calendarAppURL(of: entry) : nil
    }
}

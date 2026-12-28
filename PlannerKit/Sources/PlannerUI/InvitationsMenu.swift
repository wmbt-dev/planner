import PlannerCore
import SwiftUI

/// The invitations the user has not answered, in one place. Picking one goes to its day and opens its details.
internal struct InvitationsMenu: View {
    internal let model: DayModel

    internal var body: some View {
        Menu("Invitations", systemImage: "envelope.badge") {
            Section("Not Answered") {
                ForEach(model.shownInvitations) { invitation in
                    Button {
                        model.open(invitation)
                    } label: {
                        Text(invitation.entry.title)
                        Text(invitation.start.formatted(
                            date: .abbreviated,
                            time: invitation.entry.isAllDay ? .omitted : .shortened
                        ))
                    }
                }
            }
        }
        .help("Invitations you have not answered")
    }
}

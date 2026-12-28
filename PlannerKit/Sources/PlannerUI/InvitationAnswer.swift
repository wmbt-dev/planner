import PlannerCore
import SwiftUI

/// The way to answer an invitation. EventKit lets no app answer one itself, so the system does it: on iPhone and
/// iPad in its own event view, which has the answer buttons, and on the Mac, which has no such view, in Calendar.
internal struct InvitationAnswer: View {
    internal let model: DayModel
    internal let entry: TimelineEntry
    @Environment(\.openURL)
    private var openURL
    @State private var isAnswering = false

    internal var body: some View {
        #if os(macOS)
        Button("Answer in Calendar", systemImage: "envelope.open") {
            Task {
                if let url = await model.calendarAppURL(of: entry) {
                    openURL(url)
                }
            }
        }
        .disabled(!model.showsRealData)
        Text("On the Mac only Calendar can answer an invitation.")
            .font(.footnote)
            .foregroundStyle(.secondary)
        #else
        Button("Answer…", systemImage: "envelope.open") { isAnswering = true }
            .disabled(!model.showsRealData)
            .sheet(isPresented: $isAnswering) { SystemEventSheet(entry: entry) }
        #endif
    }
}

import PlannerCore
import SwiftUI

/// Opens "What's New" once after the app's version changed, and not on a first install.
internal struct WhatsNewOnUpdate: ViewModifier {
    @AppStorage(ReleaseNotes.seenVersionKey)
    private var seen: String?

    @State private var isShown = false

    internal func body(content: Content) -> some View {
        content
            .sheet(isPresented: $isShown) { WhatsNewView() }
            .task {
                guard let running = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String
                else {
                    return
                }
                isShown = ReleaseNotes.showsAfterUpdate(seen: seen, running: running)
                    && !WhatsNewView.notes.releases.isEmpty
                seen = running
            }
    }
}

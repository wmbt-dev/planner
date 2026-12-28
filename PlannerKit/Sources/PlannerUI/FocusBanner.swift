import PlannerCore
import SwiftUI

/// Says that a Focus filter hides events, with a way out. Empty when no filter is active.
internal struct FocusBanner: View {
    private static let cornerRadius = 10.0
    private static let padding = 10.0
    private static let fillOpacity = 0.16

    internal let model: DayModel

    internal var body: some View {
        if model.focusSetID != nil, let set = model.effectiveSet {
            let all = model.shownEntries
            let filtered = all.count - visibleEntries(all, in: set, showsHidden: true).count
            HStack {
                Label("\(set.name) Focus is filtering ^[\(filtered) event](inflect: true)", systemImage: "moon.fill")
                Spacer()
                Button("Show all") { model.focusSetID = nil }
            }
            .font(.callout)
            .padding(Self.padding)
            .background(.indigo.opacity(Self.fillOpacity), in: .rect(cornerRadius: Self.cornerRadius))
            .padding(.horizontal)
            .padding(.bottom, Self.padding)
        }
    }
}

import PlannerCore
import SwiftUI

/// The answer to a Summarise command, in the place of the palette's list; the wombat thinks while it is written.
internal struct PaletteSummary: View {
    private static let spacing = 8.0

    internal let scope: SummaryScope
    internal let model: DayModel
    /// The summary, or why there is none; `nil` while it is written.
    @State private var result: Result<DaySummary, any Error>?
    /// One of the days is not read from the calendar yet.
    @State private var isLoading = false

    internal var body: some View {
        VStack(alignment: .leading, spacing: Self.spacing) {
            Text(scope.title)
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
            if isLoading {
                Text("Those days are still being read from your calendars. Try again in a moment.")
            } else {
                switch result {
                case let .success(summary):
                    Text(summary.text)
                        .textSelection(.enabled)

                case let .failure(error):
                    Text(error.localizedDescription)

                case nil:
                    HStack {
                        WombatThinking()
                        Text("Summarising…")
                            .foregroundStyle(.secondary)
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        // Sent once, when the user ran the command.
        .task {
            guard let request = model.summaryRequest(for: scope, now: .now) else {
                isLoading = true
                return
            }
            do {
                result = .success(try await model.summary(for: request))
            } catch {
                result = .failure(error)
            }
        }
    }
}

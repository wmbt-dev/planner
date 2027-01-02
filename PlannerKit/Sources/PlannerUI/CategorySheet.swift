import PlannerCore
import SwiftUI

/// The categories the language model proposes for the reminders of a list that have none, with "Apply" to
/// write them into the notes as tags. Nothing is written before the user has seen the proposal.
internal struct CategorySheet: View {
    internal let model: DayModel
    internal let listID: String
    @Environment(\.dismiss)
    private var dismiss
    @State private var proposals: [CategoryProposal] = []
    /// False while the model works.
    @State private var isLoaded = false
    /// Why there is no proposal.
    @State private var failure: String?

    private var note: String {
        if !proposals.isEmpty {
            return "Apply adds the category to the notes of each reminder as a tag."
        }
        // No answer for reminders that were asked about is not the same as nothing to ask about.
        let asked = CategoryRequest(list: model.remindersPane.items.filter { $0.calendarID == listID }).reminders
        return asked.isEmpty ? "Every open reminder of the list has a category." : "No categories were proposed."
    }

    @ViewBuilder private var content: some View {
        if let failure {
            Section {
                Label(failure, systemImage: "exclamationmark.triangle")
            } footer: {
                Text("Nothing was changed.")
            }
        } else if isLoaded {
            Section {
                ForEach(proposals) { proposal in
                    LabeledContent(proposal.reminder.title, value: "#\(proposal.category)")
                }
            } footer: {
                Text(note)
            }
        } else {
            ProgressView("Sorting…")
        }
    }

    internal var body: some View {
        NavigationStack {
            Form { content }
                .formStyle(.grouped)
                .navigationTitle("Sort into Categories")
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Cancel", role: .cancel) { dismiss() }
                    }
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Apply") {
                            // Not tied to the sheet: saving that began must not be cut short.
                            Task { [proposals] in await model.apply(proposals) }
                            dismiss()
                        }
                        .disabled(proposals.isEmpty)
                    }
                }
        }
        .presentationSizing(.form)
        .task {
            do {
                proposals = try await model.categoryProposals(forList: listID)
                isLoaded = true
            } catch {
                failure = error.localizedDescription
            }
        }
    }
}

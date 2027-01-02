import AIClient
import CalendarStore
import Foundation
import PlannerCore

extension DayModel {
    /// Has the language model propose a category for each open reminder of the list `listID` that has none;
    /// only their titles are sent, see `CategoryRequest`. Nothing is written. Throws a `ClaudeClient.Failure`.
    internal func categoryProposals(forList listID: String) async throws -> [CategoryProposal] {
        guard readsText else {
            throw ClaudeClient.Failure.noKey
        }
        let request = CategoryRequest(list: remindersPane.items.filter { $0.calendarID == listID })
        guard !request.reminders.isEmpty else {
            return []
        }
        let answer = try await ClaudeClient(apiKey: APIKeyStore.read() ?? "", model: .chosen)
            .answer(instructions: CategoryRequest.instructions, text: request.text, schema: CategoryRequest.schema)
        do {
            return try request.proposals(from: answer)
        } catch {
            throw ClaudeClient.Failure.noAnswer
        }
    }

    /// Writes each proposed category into the notes of its reminder as a tag, see `ReminderTags`, and reads the
    /// reminders again. The store checks and writes the reminder as it is then: one that got tags meanwhile, or
    /// is gone, is left alone, and nothing but the tag line is written. The first failed save stops the rest
    /// and is said in an alert. Fixtures cannot be changed.
    internal func apply(_ proposals: [CategoryProposal]) async {
        guard let store, showsRealData else {
            return
        }
        for proposal in proposals {
            do {
                try await store.setCategory(proposal.category, reminderID: proposal.reminder.id)
            } catch {
                remindersPane.saveError = error.localizedDescription
                break
            }
        }
        await loadReminders()
    }
}

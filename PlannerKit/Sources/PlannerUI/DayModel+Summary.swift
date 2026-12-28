import AIClient
import Foundation
import PlannerCore

extension DayModel {
    /// What a summary of `scope` would send, or `nil` while one of its days is not loaded. Only what the
    /// calendar set on screen shows goes in; `SummaryRequest` says what of an entry is sent.
    internal func summaryRequest(for scope: SummaryScope, now: Date) -> SummaryRequest? {
        let dates = scope.days(at: now, calendar: .current)
        guard dates.allSatisfy({ days[$0] != nil }) else {
            return nil
        }
        return SummaryRequest(
            scope: scope,
            days: dates.map { date in
                SummaryRequest.Day(
                    date: date,
                    entries: visible(on: date),
                    weather: WeatherModel.shared.forecast(on: date)?.spoken()
                )
            },
            now: now,
            calendar: .current,
            locale: .current,
            calendars: calendars
        )
    }

    /// Has the language model word `request`. Throws a `ClaudeClient.Failure`.
    internal func summary(for request: SummaryRequest) async throws -> DaySummary {
        guard readsText else {
            throw ClaudeClient.Failure.noKey
        }
        // The app's second call to a language model, written as the one in `entries(fromText:slot:)`: with
        // more providers the next line becomes `let answer = try await AIProvider.chosen`.
        let answer = try await ClaudeClient(apiKey: APIKeyStore.read() ?? "", model: .chosen)
            .answer(instructions: SummaryPrompt.instructions, text: request.text, schema: SummaryPrompt.schema)
        do {
            return try DaySummary(answer: answer, request: request)
        } catch {
            throw ClaudeClient.Failure.noAnswer
        }
    }
}

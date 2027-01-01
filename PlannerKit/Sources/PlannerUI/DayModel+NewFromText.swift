import AIClient
import Foundation
import PlannerCore

extension DayModel {
    /// The fewest characters worth sending.
    internal static let liveLength = 4
    private static let livePauseMilliseconds = 600

    /// Whether text can be read: the chosen provider has its key, or is the model on the device and there.
    internal var readsText: Bool {
        AIProvider.chosen.isReady
    }

    /// Reads `text` once the typing has paused. `nil` when it is too short or the typing went on, which
    /// cancels the task this runs in.
    internal func liveEntries(fromText text: String, slot: Date?) async -> Result<[ParsedEntry], any Error>? {
        guard text.trimmingCharacters(in: .whitespacesAndNewlines).count >= Self.liveLength,
              (try? await Task.sleep(for: .milliseconds(Self.livePauseMilliseconds))) != nil
        else {
            return nil
        }
        do {
            let entries = try await entries(fromText: text, slot: slot)
            return Task.isCancelled ? nil : .success(entries)
        } catch {
            return Task.isCancelled ? nil : .failure(error)
        }
    }

    /// Saves what was read as it is, each entry in the calendar or list it names, or else the usual one.
    internal func add(_ entries: [ParsedEntry]) async throws {
        for entry in entries {
            switch entry.draft {
            case .event(let event):
                try await save(.event(await withCalendar(event)), over: nil, span: .thisEvent)

            case .reminder(let reminder):
                try await save(.reminder(await withList(reminder)), over: nil, span: .thisEvent)
            }
        }
    }

    /// Has the language model read `text` and returns the drafts in it, at least one. Besides the text, only
    /// the date, the time zone, the locale and the names of the calendars and lists that accept changes leave
    /// the device, and with `slot` the time the user clicked on the grid to add the entry.
    internal func entries(fromText text: String, slot: Date?) async throws -> [ParsedEntry] {
        let own = UserDefaults.standard.string(forKey: TextEntryPrompt.defaultsKey) ?? ""
        let instructions = TextEntryPrompt.instructions(
            now: .now,
            calendar: .current,
            locale: .current,
            calendars: calendars,
            rules: own.allSatisfy(\.isWhitespace) ? TextEntryPrompt.defaultRules : own
        )
        let clicked = slot.map { TextEntryPrompt.clicked($0, calendar: .current) } ?? ""
        let answer = try await AIProvider.chosen
            .answer(instructions: instructions + clicked, text: text, schema: TextEntryPrompt.schema)
        do {
            return try ParsedEntry.all(answer: answer, day: day, now: .now, calendar: .current, calendars: calendars)
        } catch {
            throw AIFailure.noAnswer
        }
    }
}

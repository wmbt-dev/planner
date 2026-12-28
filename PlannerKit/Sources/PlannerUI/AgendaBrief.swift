import PlannerCore
import SwiftUI

/// The morning brief: today's summary above the agenda rail. It is written once and kept, on this device, until
/// the day's entries change; the user can have it written again or hide it for the day.
internal struct AgendaBrief: View {
    /// The brief written last, or why there is none, and what it was written for.
    private struct Kept: Codable {
        /// `SummaryRequest.key` of what was sent.
        var key = ""
        var summary: DaySummary?
        var failure: String?
        var written = Date.distantPast
        /// When the user hid the brief; it stays away for the rest of that day.
        var hidden: Date?
    }

    /// Where the kept brief is in the defaults.
    private static let keptKey = "aiMorningBriefKept"
    /// A sync changes the entries in bursts; only what holds this long is sent.
    private static let pauseSeconds = 3.0

    internal let model: DayModel
    @AppStorage(Self.keptKey)
    private var stored = Data()
    /// Goes up when the user asks for the brief again.
    @State private var retries = 0

    private var kept: Kept {
        (try? JSONDecoder().decode(Kept.self, from: stored)) ?? Kept()
    }

    internal var body: some View {
        let brief = kept
        let isHidden = brief.hidden.map(Calendar.current.isDateInToday) ?? false
        // Nothing is shown, and nothing sent, while today is not loaded or the brief is hidden for today. Nor
        // for fixtures: a preview must not send by itself.
        if !isHidden, model.showsRealData, let request = model.summaryRequest(for: .today, now: .now) {
            GroupBox {
                content(brief, isCurrent: brief.key == request.key)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .task(id: "\(request.key) \(retries)") { await write(request) }
        }
    }

    @ViewBuilder
    private func content(_ kept: Kept, isCurrent: Bool) -> some View {
        if !isCurrent {
            HStack {
                WombatThinking()
                Text("Summarising…")
                    .foregroundStyle(.secondary)
            }
        } else {
            VStack(alignment: .leading) {
                if let summary = kept.summary {
                    Text(summary.linked)
                        .textSelection(.enabled)
                        .environment(\.openURL, OpenURLAction { open($0, in: summary) })
                } else {
                    Text(kept.failure ?? "")
                        .foregroundStyle(.secondary)
                }
                HStack {
                    Text(kept.written, style: .time)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Spacer()
                    Button("Write Again", systemImage: "arrow.clockwise") {
                        save(Kept())
                        retries += 1
                    }
                    Button("Hide for Today", systemImage: "xmark") {
                        var hidden = kept
                        hidden.hidden = .now
                        save(hidden)
                    }
                }
                .labelStyle(.iconOnly)
                .buttonStyle(.borderless)
            }
        }
    }

    /// Asks for the brief unless the kept one is for the same entries. A failure is kept too, so that the same
    /// day is not asked about again until its entries change or the user says so.
    private func write(_ request: SummaryRequest) async {
        guard kept.key != request.key, (try? await Task.sleep(for: .seconds(Self.pauseSeconds))) != nil else {
            return
        }
        var new = Kept(key: request.key, written: .now)
        do {
            new.summary = try await model.summary(for: request)
        } catch {
            new.failure = error.localizedDescription
        }
        // The entries changed meanwhile: the next request is on its way.
        if !Task.isCancelled {
            save(new)
        }
    }

    private func save(_ new: Kept) {
        stored = (try? JSONEncoder().encode(new)) ?? Data()
    }

    /// A click on an entry's name shows its details in the panel.
    private func open(_ url: URL, in summary: DaySummary) -> OpenURLAction.Result {
        guard let index = DaySummary.mentionIndex(of: url), summary.mentions.indices.contains(index) else {
            return .systemAction
        }
        model.selectedEntryID = summary.mentions[index].entryID
        model.showsPanel = true
        return .handled
    }
}

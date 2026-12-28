import Foundation

/// A summary as the language model wrote it, checked against what it was asked about.
public struct DaySummary: Sendable, Hashable, Codable {
    /// An entry the summary names.
    public struct Mention: Sendable, Hashable, Codable {
        /// The entry's title, as it stands in the text.
        public let title: String
        /// The entry's own id, which never left the device.
        public let entryID: String
    }

    /// The keys are those of `SummaryPrompt.schema`.
    private struct Answer: Decodable {
        let summary: String
        let mentions: [String]
    }

    /// There is no summary to show.
    private struct Unreadable: Error {}

    /// More than the prompt allows with room to spare; a longer answer did not follow it.
    private static let dayLimit = 700
    private static let weekLimit = 1_200
    private static let scheme = "planner-entry"

    public let text: String
    /// The entries named, in the order of the answer.
    public let mentions: [Mention]

    /// The text with each mention's title as a link, see `mentionIndex(of:)`.
    public var linked: AttributedString {
        var result = AttributedString(text)
        for (index, mention) in mentions.enumerated() {
            if let range = result.range(of: mention.title) {
                result[range].link = URL(string: "\(Self.scheme):\(index)")
            }
        }
        return result
    }

    /// Reads the model's `answer` to `request`. Throws when it is not the JSON asked for, is empty or far too
    /// long. A mention of an entry that was not sent, or whose title is not in the text, is dropped.
    public init(answer: String, request: SummaryRequest) throws {
        let read = try JSONDecoder().decode(Answer.self, from: Data(answer.utf8))
        let summary = read.summary.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !summary.isEmpty, summary.count <= (request.scope == .week ? Self.weekLimit : Self.dayLimit) else {
            throw Unreadable()
        }
        text = summary
        mentions = read.mentions.compactMap { id in
            guard let entry = request.entries[id], !entry.title.isEmpty, summary.contains(entry.title) else {
                return nil
            }
            return Mention(title: entry.title, entryID: entry.id)
        }
    }

    /// Which of `mentions` a link of `linked` stands for; `nil` for any other link.
    public static func mentionIndex(of url: URL) -> Int? {
        url.scheme == scheme ? Int(url.absoluteString.dropFirst(scheme.count + 1)) : nil
    }
}

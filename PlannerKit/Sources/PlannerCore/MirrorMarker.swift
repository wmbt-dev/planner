import Foundation

/// The line in the notes of a mirrored event that names the rule that made it and the source occurrence it copies.
///
/// It is the only link from a copy to its source, because no EventKit identifier is stable enough to be one.
public struct MirrorMarker: Sendable, Hashable {
    private static let prefix = "wmbt-mirror:"
    private static let separator: Character = "|"
    private static let partCount = 3

    /// The rule that made the copy.
    public let ruleID: String
    /// The external identifier of the source event, shared by the occurrences of a series.
    public let sourceID: String
    /// When the source occurrence was first planned to start, in whole seconds since 1970.
    public let occurrence: Int

    /// The marker as written into the notes. The source identifier is last: it alone may hold the separator.
    public var line: String {
        "\(Self.prefix)\(ruleID)\(Self.separator)\(occurrence)\(Self.separator)\(sourceID)"
    }

    /// Whether `line` reads back as this marker; one that does not would make a copy the engine cannot find again.
    public var isReadable: Bool {
        Self(notes: line) == self
    }

    /// Creates the marker of the copy that `ruleID` makes of an occurrence.
    public init(ruleID: String, sourceID: String, occurrence: Int) {
        self.ruleID = ruleID
        self.sourceID = sourceID
        self.occurrence = occurrence
    }

    /// The marker in `notes`, on whichever line an account left it; `nil` for an ordinary event.
    public init?(notes: String?) {
        let lines = (notes ?? "").split(whereSeparator: \.isNewline).map { $0.trimmingCharacters(in: .whitespaces) }
        guard let found = lines.last(where: { $0.hasPrefix(Self.prefix) }) else {
            return nil
        }
        let parts = found.dropFirst(Self.prefix.count)
            .split(separator: Self.separator, maxSplits: Self.partCount - 1, omittingEmptySubsequences: false)
        guard parts.count == Self.partCount, let seconds = Int(parts[1]), let rule = parts.first,
              let source = parts.last, !rule.isEmpty, !source.isEmpty else {
            return nil
        }
        self.init(ruleID: String(rule), sourceID: String(source), occurrence: seconds)
    }
}

import Foundation

/// The Claude models the user can pick for reading text, see https://platform.claude.com/docs/en/about-claude/models.
public enum ClaudeModel: String, CaseIterable, Identifiable, Sendable {
    case fable = "claude-fable-5-2"
    case haiku = "claude-haiku-5-5"
    case opus = "claude-opus-5-6"
    case sonnet = "claude-sonnet-5-6"

    /// Where the user's choice is kept in the defaults.
    public static let defaultsKey = "aiModel"

    /// The model the user chose, or the usual one.
    public static var chosen: Self {
        UserDefaults.standard.string(forKey: defaultsKey).flatMap(Self.init) ?? .opus
    }

    public var id: String { rawValue }

    /// The name to show, with a word on what the choice costs.
    public var name: String {
        switch self {
        case .fable:
            "Claude Fable 5.2 (most capable, dearest)"

        case .haiku:
            "Claude Haiku 5.5 (fastest, cheapest)"

        case .opus:
            "Claude Opus 5.6"

        case .sonnet:
            "Claude Sonnet 5.6 (cheaper)"
        }
    }

    /// Whether the API can retry a declined request on another model; Haiku has no such fallback.
    internal var hasFallback: Bool { self != .haiku }
}

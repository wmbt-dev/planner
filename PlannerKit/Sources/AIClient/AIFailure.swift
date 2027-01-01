import Foundation

/// Why there is no answer from the chosen provider, in words the user can act on.
public enum AIFailure: LocalizedError, Hashable {
    case noAnswer
    case noKey
    case offline
    case rateLimited
    case rejectedKey
    case status(Int)
    /// The provider cannot be used at all; the text says why.
    case unavailable(String)

    private static let unauthorized = 401
    private static let forbidden = 403
    private static let rateLimit = 429

    public var errorDescription: String? {
        switch self {
        case .noAnswer:
            "The answer could not be read. Try again, or word it differently."

        case .noKey:
            "Add an API key for the chosen provider in the settings, under AI."

        case .offline:
            "The AI provider could not be reached. Check the network connection and try again."

        case .rateLimited:
            "The key has reached its rate or spend limit. Wait a moment and try again."

        case .rejectedKey:
            "The AI provider rejected the key. Check it in the settings, under AI."

        case .status(let code):
            "The AI provider answered with error \(code). Try again later."

        case .unavailable(let reason):
            reason
        }
    }

    /// The failure an HTTP status other than success stands for.
    internal init(status: Int) {
        self = [Self.unauthorized, Self.forbidden].contains(status) ? .rejectedKey
            : status == Self.rateLimit ? .rateLimited : .status(status)
    }
}

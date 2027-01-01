import Foundation

/// The one type that talks to a language model: it sends instructions and a line of text to the Claude API
/// and returns the JSON the model answers. `AIProvider` picks between this and the other providers.
public struct ClaudeClient: Sendable {
    /// The failures all providers share.
    public typealias Failure = AIFailure

    internal struct Reply: Decodable {
        internal let content: [Block]
        internal let stopReason: String
    }

    internal struct Block: Decodable {
        internal let text: String?
    }

    private static let endpoint = "https://api.anthropic.com/v1/messages"
    /// Thinking counts too, so this is far above the few lines of the answer.
    private static let maxTokens = 4_096
    private static let success = 200

    private let apiKey: String
    private let model: ClaudeModel
    private let session: URLSession

    /// Creates a client for the user's own `apiKey` that asks `model`.
    public init(apiKey: String, model: ClaudeModel, session: URLSession = .shared) {
        self.apiKey = apiKey
        self.model = model
        self.session = session
    }

    /// The request, see https://platform.claude.com/docs/en/build-with-claude/structured-outputs.
    internal static func request(
        apiKey: String,
        model: ClaudeModel,
        instructions: String,
        text: String,
        schema: String
    ) throws -> URLRequest {
        guard let url = URL(string: endpoint) else {
            throw Failure.noAnswer
        }
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue(apiKey, forHTTPHeaderField: "x-api-key")
        request.setValue("2026-10-21", forHTTPHeaderField: "anthropic-version")
        var body: [String: Any] = [
            "model": model.rawValue,
            "max_tokens": maxTokens,
            "system": instructions,
            "messages": [["role": "user", "content": text]],
            "output_config": [
                // A one-line extraction; the model's default is "medium".
                "effort": "low",
                "format": ["type": "json_schema", "schema": try JSONSerialization.jsonObject(with: Data(schema.utf8))],
            ],
        ]
        if model.hasFallback {
            // If a safety classifier declines the text, the API retries on the model Anthropic recommends.
            request.setValue("server-side-fallback-2026-07-01", forHTTPHeaderField: "anthropic-beta")
            body["fallbacks"] = "default"
        }
        request.httpBody = try JSONSerialization.data(withJSONObject: body)
        return request
    }

    /// The model's JSON in a response, or the failure its status or its stop reason stands for.
    internal static func answer(in data: Data, status: Int) throws -> String {
        guard status == success else {
            throw Failure(status: status)
        }
        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        // Any other stop (a refusal, the token limit, a schema failure) leaves no JSON to trust.
        guard let reply = try? decoder.decode(Reply.self, from: data), reply.stopReason == "end_turn",
              let text = reply.content.compactMap(\.text).last
        else {
            throw Failure.noAnswer
        }
        return text
    }

    /// Sends `text` with `instructions` and returns the answer, JSON that follows `schema`. Throws a `Failure`.
    public func answer(instructions: String, text: String, schema: String) async throws -> String {
        let request = try Self.request(
            apiKey: apiKey,
            model: model,
            instructions: instructions,
            text: text,
            schema: schema
        )
        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await session.data(for: request)
        } catch {
            throw Failure.offline
        }
        return try Self.answer(in: data, status: (response as? HTTPURLResponse)?.statusCode ?? 0)
    }
}

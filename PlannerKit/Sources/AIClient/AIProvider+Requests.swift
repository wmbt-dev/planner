import Foundation

/// What each service wants to be sent and how it answers: pure, so tests cover it without a network.
extension AIProvider {
    internal static let success = 200

    /// The body of a Chat Completions request, the form OpenAI and OpenRouter share, see
    /// https://developers.openai.com/api/docs/guides/structured-outputs.
    internal static func chatBody(
        model: String,
        instructions: String,
        text: String,
        schema: Any,
        isRouted: Bool
    ) -> [String: Any] {
        var body: [String: Any] = [
            "model": model,
            "messages": [["role": "system", "content": instructions], ["role": "user", "content": text]],
            "response_format": [
                "type": "json_schema",
                "json_schema": ["name": "answer", "strict": true, "schema": schema],
            ],
        ]
        if isRouted {
            // Only hosts that keep to the schema, see https://openrouter.ai/docs/features/structured-outputs.
            body["provider"] = ["require_parameters": true]
        }
        return body
    }

    /// The text of a Chat Completions response that ended by itself and is no refusal.
    internal static func chatText(in data: Data) -> String? {
        guard let reply = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let choice = (reply["choices"] as? [[String: Any]])?.first,
              choice["finish_reason"] as? String == "stop",
              let message = choice["message"] as? [String: Any], message["refusal"] as? String == nil
        else {
            return nil
        }
        return message["content"] as? String
    }

    /// The body of a `generateContent` request, see https://aistudio.google.com/docs/structured-output.
    internal static func geminiBody(instructions: String, text: String, schema: Any) -> [String: Any] {
        [
            "systemInstruction": ["parts": [["text": instructions]]],
            "contents": [["role": "user", "parts": [["text": text]]]],
            // `responseJsonSchema` takes JSON Schema as it is; `responseSchema` is a narrower dialect.
            "generationConfig": ["responseMimeType": "application/json", "responseJsonSchema": schema],
        ]
    }

    /// The text of a `generateContent` response that ended by itself, without the model's thoughts. A blocked
    /// prompt has no candidates, and a blocked or cut answer ends otherwise.
    internal static func geminiText(in data: Data) -> String? {
        guard let reply = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let candidate = (reply["candidates"] as? [[String: Any]])?.first,
              candidate["finishReason"] as? String == "STOP",
              let parts = (candidate["content"] as? [String: Any])?["parts"] as? [[String: Any]]
        else {
            return nil
        }
        return parts.filter { $0["thought"] as? Bool != true }.compactMap { $0["text"] as? String }.joined()
    }

    /// Where a request for `model` goes; only Gemini names the model in the address.
    internal func endpoint(model: String) -> URL? {
        switch self {
        case .apple, .claude:
            nil

        case .gemini:
            // https://aistudio.google.com/api-reference/generate-content/generate-content
            model.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed).flatMap { name in
                URL(string: "https://generativelanguage.googleapis.com/v1beta/models/\(name):generateContent")
            }

        case .openAI:
            // https://developers.openai.com/api/reference/resources/chat
            URL(string: "https://api.openai.com/v1/chat/completions")

        case .openRouter:
            // https://openrouter.ai/docs/api-reference/overview
            URL(string: "https://openrouter.ai/api/v1/chat/completions")
        }
    }
}

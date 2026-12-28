@testable import AIClient
import Foundation
import Testing

/// The schema of the app in small: a field that may be null, as the services are sent it.
private let schema = """
    {
        "type": "object", "additionalProperties": false, "required": ["title", "start"],
        "properties": {"title": {"type": "string"}, "start": {"type": ["string", "null"]}}
    }
    """

/// A Chat Completions response in the shape of the OpenAI and OpenRouter references, written by hand.
private func chat(
    finish: String,
    content: String = "\"{\\\"kind\\\": \\\"event\\\"}\"",
    refusal: String = "null"
) -> Data {
    Data(
        """
        {
            "id": "chatcmpl-1", "object": "chat.completion", "created": 1, "model": "gpt-6.2-sol",
            "choices": [{
                "index": 0, "finish_reason": "\(finish)", "native_finish_reason": "completed",
                "message": {"role": "assistant", "content": \(content), "refusal": \(refusal)}
            }],
            "usage": {"prompt_tokens": 400, "completion_tokens": 60, "total_tokens": 460}
        }
        """.utf8
    )
}

/// A `generateContent` response in the shape of the Gemini reference, with a thought before the answer.
private func gemini(finish: String) -> Data {
    Data(
        """
        {
            "candidates": [{
                "content": {"role": "model", "parts": [
                    {"text": "Thinking.", "thought": true}, {"text": "{\\"kind\\": "}, {"text": "\\"event\\"}"}
                ]},
                "finishReason": "\(finish)", "index": 0
            }],
            "usageMetadata": {"promptTokenCount": 400, "thoughtsTokenCount": 20}, "modelVersion": "gemini-helium"
        }
        """.utf8
    )
}

private func sent(in request: URLRequest) throws -> [String: Any] {
    try #require(try JSONSerialization.jsonObject(with: request.httpBody ?? Data()) as? [String: Any])
}

/// The provider, then where its request goes and the header that carries the key.
@Test(arguments: [
    (AIProvider.openAI, "https://api.openai.com/v1/chat/completions", "Authorization", "Bearer sk-test"),
    (.openRouter, "https://openrouter.ai/api/v1/chat/completions", "Authorization", "Bearer sk-test"),
    (
        .gemini,
        "https://generativelanguage.googleapis.com/v1beta/models/some-model:generateContent",
        "x-goog-api-key",
        "sk-test"
    ),
])
internal func requestGoesToTheProviderWithItsKey(
    provider: AIProvider,
    url: String,
    header: String,
    value: String
) throws {
    let request = try provider.request(
        apiKey: "sk-test",
        model: "some-model",
        instructions: "",
        text: "",
        schema: schema
    )

    #expect(request.url?.absoluteString == url)
    #expect(request.httpMethod == "POST")
    #expect(request.value(forHTTPHeaderField: header) == value)
    #expect(request.value(forHTTPHeaderField: "Content-Type") == "application/json")
    #expect(request.allHTTPHeaderFields?.count == 2)
}

/// OpenAI and OpenRouter take the same body; only OpenRouter is told to route to hosts that keep to the schema.
@Test(arguments: [(AIProvider.openAI, false), (.openRouter, true)])
internal func chatRequestCarriesNothingButWhatItWasGiven(provider: AIProvider, isRouted: Bool) throws {
    let body = try sent(
        in: provider.request(apiKey: "k", model: "a/b", instructions: "Read it.", text: "Lunch", schema: schema)
    )
    let format = body["response_format"] as? [String: Any]
    let named = format?["json_schema"] as? [String: Any]
    let given = named?["schema"] as? [String: Any]

    #expect(Set(body.keys) == Set(["model", "messages", "response_format"] + (isRouted ? ["provider"] : [])))
    #expect(body["model"] as? String == "a/b")
    #expect(
        body["messages"] as? [[String: String]]
            == [["role": "system", "content": "Read it."], ["role": "user", "content": "Lunch"]]
    )
    #expect(format?["type"] as? String == "json_schema")
    #expect(named?["strict"] as? Bool == true)
    #expect(given?["required"] as? [String] == ["title", "start"])
    #expect((body["provider"] as? [String: Bool]) == (isRouted ? ["require_parameters": true] : nil))
}

@Test
internal func geminiRequestCarriesNothingButWhatItWasGiven() throws {
    let body = try sent(
        in: AIProvider.gemini.request(apiKey: "k", model: "m", instructions: "Read it.", text: "Lunch", schema: schema)
    )
    let config = body["generationConfig"] as? [String: Any]
    let system = body["systemInstruction"] as? [String: [[String: String]]]

    #expect(Set(body.keys) == ["systemInstruction", "contents", "generationConfig"])
    #expect(system == ["parts": [["text": "Read it."]]])
    #expect(String(data: try JSONSerialization.data(withJSONObject: body), encoding: .utf8)?.contains("Lunch") == true)
    #expect(config?["responseMimeType"] as? String == "application/json")
    #expect((config?["responseJsonSchema"] as? [String: Any])?["required"] as? [String] == ["title", "start"])
}

@Test(arguments: [
    (AIProvider.openAI, chat(finish: "stop")),
    (.openRouter, chat(finish: "stop")),
    (.gemini, gemini(finish: "STOP")),
])
internal func answerIsTheTextOfAResponseThatEndedByItself(provider: AIProvider, response: Data) throws {
    #expect(try provider.answer(in: response, status: 200) == "{\"kind\": \"event\"}")
}

/// The provider, the status and the body of a response, then the failure the user is told about.
@Test(arguments: [
    (AIProvider.openAI, 200, chat(finish: "length"), AIFailure.noAnswer),
    (.openAI, 200, chat(finish: "content_filter"), .noAnswer),
    (.openAI, 200, chat(finish: "stop", content: "null", refusal: "\"I cannot help with that.\""), .noAnswer),
    (.openAI, 200, chat(finish: "stop", content: "null"), .noAnswer),
    (.openAI, 200, Data("{\"choices\": []}".utf8), .noAnswer),
    (.openRouter, 200, Data("{\"error\": {\"code\": 502, \"message\": \"Provider failed\"}}".utf8), .noAnswer),
    (.openRouter, 402, Data(), .status(402)),
    (.openAI, 401, Data(), .rejectedKey),
    (.openAI, 429, Data(), .rateLimited),
    (.gemini, 200, gemini(finish: "MAX_TOKENS"), .noAnswer),
    (.gemini, 200, gemini(finish: "SAFETY"), .noAnswer),
    (.gemini, 200, Data("{\"promptFeedback\": {\"blockReason\": \"SAFETY\"}}".utf8), .noAnswer),
    (.gemini, 200, Data("{\"candidates\": [{\"finishReason\": \"STOP\"}]}".utf8), .noAnswer),
    (.gemini, 401, Data(), .rejectedKey),
    (.gemini, 403, Data(), .rejectedKey),
    (.gemini, 429, Data(), .rateLimited),
    (.gemini, 400, Data(), .status(400)),
])
internal func responseWithoutAnAnswerIsAFailure(provider: AIProvider, status: Int, body: Data, failure: AIFailure) {
    #expect(throws: failure) { try provider.answer(in: body, status: status) }
    #expect(failure.errorDescription?.isEmpty == false)
}

/// Each provider has a Keychain entry and a model setting of its own; Claude keeps the ones it had.
@Test
internal func providersShareNoSetting() {
    #expect(Set(AIProvider.allCases.map(\.modelDefaultsKey)).count == AIProvider.allCases.count)
    #expect(Set(AIProvider.allCases.map(\.rawValue)).count == AIProvider.allCases.count)
    #expect(AIProvider.claude.rawValue == "claude")
    #expect(AIProvider.claude.modelDefaultsKey == "aiModel")
    #expect(AIProvider.allCases.filter(\.needsKey).filter { $0 != .claude }.allSatisfy { !$0.models.isEmpty })
    #expect(!AIProvider.apple.needsKey)
}

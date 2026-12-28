@testable import AIClient
import Foundation
import Testing

/// A response of the Messages API with one thinking block and one text block, as recorded from the documentation.
private func response(stop: String, text: String = "{\\\"kind\\\": \\\"event\\\"}") -> Data {
    Data(
        """
        {
            "id": "msg_01", "type": "message", "role": "assistant", "model": "claude-opus-5-6",
            "content": [{"type": "thinking", "thinking": "", "signature": "abc"}, {"type": "text", "text": "\(text)"}],
            "stop_reason": "\(stop)", "usage": {"input_tokens": 400, "output_tokens": 60}
        }
        """.utf8
    )
}

@Test
internal func requestCarriesTheKeyAndNothingButWhatItWasGiven() throws {
    let request = try ClaudeClient.request(
        apiKey: "sk-test",
        model: .opus,
        instructions: "Read it.",
        text: "Lunch tomorrow",
        schema: "{\"type\": \"object\"}"
    )
    let body = try #require(try JSONSerialization.jsonObject(with: request.httpBody ?? Data()) as? [String: Any])
    let config = body["output_config"] as? [String: Any]
    let format = config?["format"] as? [String: Any]

    #expect(request.url?.absoluteString == "https://api.anthropic.com/v1/messages")
    #expect(request.httpMethod == "POST")
    #expect(request.value(forHTTPHeaderField: "x-api-key") == "sk-test")
    #expect(request.value(forHTTPHeaderField: "anthropic-version") == "2026-10-21")
    #expect(Set(body.keys) == ["model", "max_tokens", "system", "messages", "output_config", "fallbacks"])
    #expect(body["system"] as? String == "Read it.")
    #expect(body["messages"] as? [[String: String]] == [["role": "user", "content": "Lunch tomorrow"]])
    #expect(format?["type"] as? String == "json_schema")
    #expect(format?["schema"] as? [String: String] == ["type": "object"])
}

@Test
internal func answerIsTheTextOfAResponseThatEndedItsTurn() throws {
    #expect(try ClaudeClient.answer(in: response(stop: "end_turn"), status: 200) == "{\"kind\": \"event\"}")
}

/// The status and the body of a response, then the failure the user is told about.
@Test(arguments: [
    (200, response(stop: "refusal"), ClaudeClient.Failure.noAnswer),
    (200, response(stop: "max_tokens"), .noAnswer),
    (200, response(stop: "schema_enforcement_failed"), .noAnswer),
    (200, Data("<html>".utf8), .noAnswer),
    (200, Data("{\"content\": [], \"stop_reason\": \"end_turn\"}".utf8), .noAnswer),
    (401, Data(), .rejectedKey),
    (403, Data(), .rejectedKey),
    (429, Data(), .rateLimited),
    (529, Data(), .status(529)),
    (0, Data(), .status(0)),
])
internal func responseWithoutAnAnswerIsAFailureToActOn(status: Int, body: Data, failure: ClaudeClient.Failure) {
    #expect(throws: failure) { try ClaudeClient.answer(in: body, status: status) }
    #expect(failure.errorDescription?.isEmpty == false)
}

/// Haiku has no server-side fallback, so the request asks for none.
@Test
internal func haikuAsksForNoFallback() throws {
    let request = try ClaudeClient.request(apiKey: "sk-test", model: .haiku, instructions: "", text: "", schema: "{}")
    let body = try #require(try JSONSerialization.jsonObject(with: request.httpBody ?? Data()) as? [String: Any])

    #expect(body["model"] as? String == "claude-haiku-5-5")
    #expect(body["fallbacks"] == nil)
    #expect(request.value(forHTTPHeaderField: "anthropic-beta") == nil)
}

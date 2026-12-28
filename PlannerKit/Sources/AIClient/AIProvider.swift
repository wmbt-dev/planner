import Foundation

/// Where the text the user types is read: one of the services the user has a key for, or the model on the device.
public enum AIProvider: String, CaseIterable, Identifiable, Sendable {
    case apple = "apple"
    case claude = "claude"
    case gemini = "gemini"
    case openAI = "openai"
    case openRouter = "openrouter"

    /// Where the user's choice is kept in the defaults.
    public static let defaultsKey = "aiProvider"

    /// The provider the user chose, or the one the app started with.
    public static var chosen: Self {
        UserDefaults.standard.string(forKey: defaultsKey).flatMap(Self.init) ?? .claude
    }

    public var id: String { rawValue }

    /// The name to show, with who runs it.
    public var name: String {
        switch self {
        case .apple:
            "Apple Intelligence (on device)"

        case .claude:
            "Claude (Anthropic)"

        case .gemini:
            "Gemini (Google)"

        case .openAI:
            "OpenAI"

        case .openRouter:
            "OpenRouter"
        }
    }

    /// Whether the provider is a service that wants the user's own key.
    public var needsKey: Bool { self != .apple }

    /// The models to offer, the usual one first; the user can type any other. Empty where the choice is not
    /// a name: Claude has `ClaudeModel`, and the device has one model. Names as of December 2026, from
    /// https://developers.openai.com/api/docs/models, https://openrouter.ai/models and
    /// https://aistudio.google.com/docs/models.
    public var models: [String] {
        switch self {
        case .apple, .claude:
            []

        case .gemini:
            ["gemini-helium", "gemini-4-neon", "gemini-4-carbon", "gemini-3.5-flash-lite"]

        case .openAI:
            ["gpt-6.2-sol", "gpt-6.3-astra", "gpt-6.1-terra", "gpt-6-luna"]

        case .openRouter:
            [
                "anthropic/claude-sonnet-5.6",
                "anthropic/claude-haiku-5.5",
                "openai/gpt-6.2-sol",
                "openai/gpt-6-luna",
                "google/gemini-4-neon",
                "openrouter/auto",
            ]
        }
    }

    /// Where the user's model for this provider is kept in the defaults; empty or absent for the usual one.
    public var modelDefaultsKey: String {
        self == .claude ? ClaudeModel.defaultsKey : "aiModel.\(rawValue)"
    }

    /// The model the user chose or typed for this provider, or the usual one.
    public var model: String {
        let own = UserDefaults.standard.string(forKey: modelDefaultsKey)?.trimmingCharacters(in: .whitespaces) ?? ""
        return own.isEmpty ? models.first ?? "" : own
    }

    /// Why the provider cannot be used on this device, or `nil` when it can. Only the model on the device
    /// can be missing; a service is there as long as the network is.
    public var unavailability: String? {
        self == .apple ? AppleIntelligence.unavailability : nil
    }

    /// Whether text can be sent: there is a key, or the model on the device is there.
    public var isReady: Bool {
        needsKey ? APIKeyStore.read(for: self) != nil : unavailability == nil
    }

    /// The request to a service that takes a key. Claude and the device have code of their own.
    internal func request(
        apiKey: String,
        model: String,
        instructions: String,
        text: String,
        schema: String
    ) throws -> URLRequest {
        let format = try JSONSerialization.jsonObject(with: Data(schema.utf8))
        guard let url = endpoint(model: model) else {
            throw AIFailure.noAnswer
        }
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        let body: [String: Any]
        if self == .gemini {
            request.setValue(apiKey, forHTTPHeaderField: "x-goog-api-key")
            body = Self.geminiBody(instructions: instructions, text: text, schema: format)
        } else {
            request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
            body = Self.chatBody(
                model: model,
                instructions: instructions,
                text: text,
                schema: format,
                isRouted: self == .openRouter
            )
        }
        request.httpBody = try JSONSerialization.data(withJSONObject: body)
        return request
    }

    /// The model's JSON in a response of that service, or the failure its status or its end stands for.
    internal func answer(in data: Data, status: Int) throws -> String {
        guard status == Self.success else {
            throw AIFailure(status: status)
        }
        guard let text = self == .gemini ? Self.geminiText(in: data) : Self.chatText(in: data), !text.isEmpty else {
            throw AIFailure.noAnswer
        }
        return text
    }

    /// Sends `text` with `instructions` to this provider and returns the answer, JSON that follows `schema`.
    /// Throws an `AIFailure`.
    public func answer(
        instructions: String,
        text: String,
        schema: String,
        session: URLSession = .shared
    ) async throws -> String {
        if self == .apple {
            return try await AppleIntelligence.answer(instructions: instructions, text: text, schema: schema)
        }
        guard let key = APIKeyStore.read(for: self) else {
            throw AIFailure.noKey
        }
        if self == .claude {
            return try await ClaudeClient(apiKey: key, model: .chosen, session: session)
                .answer(instructions: instructions, text: text, schema: schema)
        }
        let request = try request(apiKey: key, model: model, instructions: instructions, text: text, schema: schema)
        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await session.data(for: request)
        } catch {
            throw AIFailure.offline
        }
        return try answer(in: data, status: (response as? HTTPURLResponse)?.statusCode ?? 0)
    }
}

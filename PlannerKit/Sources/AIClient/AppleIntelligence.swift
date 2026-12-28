import Foundation
import FoundationModels

/// The model on the device, through the Foundation Models framework: no key, and nothing leaves the device.
internal enum AppleIntelligence {
    /// Why the model cannot be used now, or `nil` when it can.
    internal static var unavailability: String? {
        let model = SystemLanguageModel.default
        return reason(for: model.availability)
            ?? (model.supportsLocale() ? nil : "Apple Intelligence does not support the language of this device.")
    }

    /// What to tell the user about `availability`, or `nil` when the model is there.
    internal static func reason(for availability: SystemLanguageModel.Availability) -> String? {
        switch availability {
        case .available:
            nil

        case .unavailable(.deviceNotEligible):
            "This device cannot run Apple Intelligence. Choose another provider."

        case .unavailable(.appleIntelligenceNotEnabled):
            "Apple Intelligence is turned off. Turn it on in the system settings."

        case .unavailable(.modelNotReady):
            "The Apple Intelligence model is not ready yet; it may still be downloading. Try again later."

        case .unavailable:
            "Apple Intelligence is not available on this device or in this region."
        }
    }

    /// `schema`, JSON Schema, in the form the framework reads. It knows no `["string", "null"]`, so a field that
    /// may be null becomes one that may be left out, which the reader of the answer takes the same way. And
    /// it wants each object to have a title and the order to write its fields in, here that of `required`.
    internal static func frameworkForm(_ schema: Any, title: String) -> Any {
        guard var object = schema as? [String: Any] else {
            return schema
        }
        if let items = object["items"] {
            object["items"] = frameworkForm(items, title: title)
        }
        guard var properties = object["properties"] as? [String: Any] else {
            return object
        }
        let required = object["required"] as? [String] ?? []
        var optional: Set<String> = []
        for (name, value) in properties {
            var property = value as? [String: Any] ?? [:]
            if let types = property["type"] as? [String], types.contains("null") {
                property["type"] = types.first { $0 != "null" }
                optional.insert(name)
            }
            properties[name] = frameworkForm(property, title: name)
        }
        object["properties"] = properties
        object["required"] = required.filter { !optional.contains($0) }
        object["x-order"] = required + properties.keys.filter { !required.contains($0) }.sorted()
        object["additionalProperties"] = object["additionalProperties"] ?? false
        object["title"] = object["title"] ?? title
        return object
    }

    /// The schema the model's answer is held to, from the JSON Schema the services get.
    internal static func generationSchema(_ schema: String) throws -> GenerationSchema {
        let json = frameworkForm(try JSONSerialization.jsonObject(with: Data(schema.utf8)), title: "Answer")
        return try JSONDecoder().decode(GenerationSchema.self, from: JSONSerialization.data(withJSONObject: json))
    }

    /// Has the model on the device answer `text` with JSON that follows `schema`.
    internal static func answer(instructions: String, text: String, schema: String) async throws -> String {
        if let unavailability {
            throw AIFailure.unavailable(unavailability)
        }
        do {
            let session = LanguageModelSession(instructions: instructions)
            return try await session.respond(to: text, schema: try generationSchema(schema)).content.jsonString
        } catch {
            // The framework's own words: a refusal, a text too long for the model, a language it cannot read.
            throw AIFailure.unavailable(error.localizedDescription)
        }
    }
}

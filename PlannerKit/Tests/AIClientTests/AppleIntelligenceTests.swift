@testable import AIClient
import Foundation
import FoundationModels
import Testing

/// The model on the device is never asked here: these cover what is decided before and around it.
@Test(arguments: [
    SystemLanguageModel.Availability.unavailable(.deviceNotEligible),
    .unavailable(.appleIntelligenceNotEnabled),
    .unavailable(.modelNotReady),
])
internal func missingModelIsSaidInWords(availability: SystemLanguageModel.Availability) {
    #expect(AppleIntelligence.reason(for: availability)?.isEmpty == false)
    #expect(AppleIntelligence.reason(for: .available) == nil)
}

@Test
internal func reasonsDiffer() {
    let reasons: [SystemLanguageModel.Availability] = [
        .unavailable(.deviceNotEligible), .unavailable(.appleIntelligenceNotEnabled), .unavailable(.modelNotReady),
    ]

    #expect(Set(reasons.map(AppleIntelligence.reason)).count == reasons.count)
}

/// A field that may be null is one that may be left out; the rest of the schema stays, however deep.
@Test
internal func nullableFieldsBecomeOptional() throws {
    let schema = """
        {"type": "object", "required": ["entries"], "properties": {"entries": {"type": "array", "items": {
            "type": "object", "additionalProperties": false, "required": ["kind", "start", "minutes", "isAllDay"],
            "properties": {
                "kind": {"type": "string", "enum": ["event", "reminder"]},
                "start": {"type": ["string", "null"]},
                "minutes": {"type": ["integer", "null"]},
                "isAllDay": {"type": "boolean"}
            }
        }}}}
        """
    let json = try JSONSerialization.jsonObject(with: Data(schema.utf8))
    let root = try #require(AppleIntelligence.frameworkForm(json, title: "Answer") as? [String: Any])
    let entries = (root["properties"] as? [String: Any])?["entries"] as? [String: Any]
    let item = try #require(entries?["items"] as? [String: Any])
    let properties = item["properties"] as? [String: [String: Any]]

    #expect(root["required"] as? [String] == ["entries"])
    #expect(item["required"] as? [String] == ["kind", "isAllDay"])
    #expect(item["x-order"] as? [String] == ["kind", "start", "minutes", "isAllDay"])
    #expect(properties?["start"]?["type"] as? String == "string")
    #expect(properties?["minutes"]?["type"] as? String == "integer")
    #expect(properties?["kind"]?["enum"] as? [String] == ["event", "reminder"])
    #expect(item["additionalProperties"] as? Bool == false)
    #expect(root["title"] as? String == "Answer")
    #expect(item["title"] as? String == "entries")
    // The framework takes the result, which it does not with the nulls in.
    #expect(throws: Never.self) { try AppleIntelligence.generationSchema(schema) }
}

import Foundation

/// Why the engine does not run a rule, or does not write what it planned. A refused pass has written nothing.
public enum MirrorRefusal: LocalizedError, Hashable, Sendable {
    /// The rule is switched off; only a dry run is allowed.
    case disabled
    /// The target is one of the sources.
    case targetIsSource
    /// The target calendar is not there, or is a reminder list.
    case targetMissing
    /// The target calendar cannot be written.
    case targetReadOnly
    /// The pass would delete this many copies, more than `MirrorPass.deleteCap`.
    case tooManyDeletes(Int)
    /// The pass would change or delete an event that is not a copy of this rule in its target calendar.
    case unmarkedEvent
    /// The rule's identifier cannot be written into a marker.
    case unusableRuleID

    /// The reason in a sentence, for the settings.
    public var errorDescription: String? {
        switch self {
        case .disabled:
            "This mirror is switched off."

        case .targetIsSource:
            "The target calendar is one of the source calendars."

        case .targetMissing:
            "The target calendar was not found."

        case .targetReadOnly:
            "The target calendar cannot be changed."

        case let .tooManyDeletes(count):
            "This would remove \(count) copies at once; the limit is \(MirrorPass.deleteCap). Nothing was changed."

        case .unmarkedEvent:
            "This would change an event that is not a copy of this mirror. Nothing was changed."

        case .unusableRuleID:
            "This mirror has an identifier that cannot be written into its copies."
        }
    }
}

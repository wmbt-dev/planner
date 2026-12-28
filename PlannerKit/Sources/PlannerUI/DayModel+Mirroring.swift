import CalendarStore
import PlannerCore

extension DayModel {
    /// The mirror rules the user made, for the settings.
    internal var mirrorRules: [MirrorRule] {
        saved.mirrorRules
    }

    #if os(macOS)
    /// The engine on the model's own store, for the settings; `nil` while fixtures are shown.
    internal var mirrorActions: MirrorActions? {
        guard let store, showsRealData else {
            return nil
        }
        return MirrorActions(preview: { try await store.mirrorPlan(for: $0) }, run: { try await store.mirror($0) })
    }
    #endif

    /// Saves a mirror rule the user edited or switched, or adds a new one.
    internal func save(_ rule: MirrorRule) {
        updateSaved { $0.save(rule) }
    }

    /// Deletes a mirror rule. The copies it made stay in the target calendar.
    internal func deleteMirrorRule(_ ruleID: String) {
        updateSaved { $0.deleteMirrorRule(ruleID) }
    }
}

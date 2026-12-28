#if os(macOS)
import Foundation
import PlannerCore

// Mirroring runs on the Mac only: nothing can wake an iPhone app when a calendar changes.
extension EventKitStore {
    /// A dry run of `rule`: what a pass would add, change and remove now. Writes nothing, and works for a rule
    /// that is off. Throws a `MirrorRefusal` when the rule must not run.
    public func mirrorPlan(for rule: MirrorRule) throws -> MirrorPlan {
        try pass(of: rule, writes: false)
    }

    /// Runs one pass of `rule` and returns what it wrote. Throws a `MirrorRefusal`, having written nothing, when
    /// the rule is off or must not run or the pass would delete too much, and EventKit's error when saving fails.
    public func mirror(_ rule: MirrorRule) throws -> MirrorPlan {
        try pass(of: rule, writes: true)
    }

    private func pass(of rule: MirrorRule, writes: Bool) throws -> MirrorPlan {
        var mirror = EventKitMirror(calendars: calendars, store: store)
        return try runMirror(rule, in: &mirror, writes: writes, today: .now, calendar: .current)
    }
}
#endif

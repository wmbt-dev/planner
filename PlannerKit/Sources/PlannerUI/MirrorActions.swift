import PlannerCore

/// The mirroring engine as the settings see it: two closures, so the settings never name the engine.
public struct MirrorActions: Sendable {
    /// One pass of a rule, which returns what it would write or what it wrote.
    /// Throws when the engine refuses the rule or saving fails; a pass that threw has written nothing.
    public typealias Pass = @Sendable (MirrorRule) async throws -> MirrorPlan

    /// The dry run: what a pass of the rule would write. Must write nothing.
    public let preview: Pass
    /// Applies a pass of the rule and returns what it wrote.
    public let run: Pass

    /// Creates the pair from the engine's dry run and its run.
    public init(preview: @escaping Pass, run: @escaping Pass) {
        self.preview = preview
        self.run = run
    }
}

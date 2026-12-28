#if os(macOS)
import PlannerCore
import SwiftUI

/// What a pass of a rule would do, from the engine's dry run, with "Mirror Now" to apply it;
/// after that, what the pass did. Nothing is written before the user has seen the preview.
internal struct MirrorPlanSheet: View {
    internal let rule: MirrorRule
    internal let actions: MirrorActions
    @Environment(\.dismiss)
    private var dismiss
    /// The preview, then what the run wrote; `nil` while the engine works.
    @State private var plan: MirrorPlan?
    @State private var isApplied = false
    /// Why the engine refused the preview or the run; a refused pass has written nothing.
    @State private var failure: String?

    private var note: String {
        if isApplied {
            "Mirror Now made these changes in the target calendar."
        } else if plan?.isEmpty == true {
            "The mirror is up to date."
        } else if rule.isEnabled {
            "Nothing is written until you choose Mirror Now."
        } else {
            "Nothing is written. Switch the rule on to let Planner write to the target calendar."
        }
    }

    @ViewBuilder private var content: some View {
        if let failure {
            Section {
                Label(failure, systemImage: "exclamationmark.triangle")
            } footer: {
                Text("Nothing was written to the target calendar.")
            }
        } else if let plan {
            counts(plan)
            list(isApplied ? "Added" : "To Add", plan.creates)
            list(isApplied ? "Changed" : "To Change", plan.updates)
            list(isApplied ? "Removed" : "To Remove", plan.deletes)
        } else {
            ProgressView(isApplied ? "Mirroring…" : "Reading calendars…")
        }
    }

    internal var body: some View {
        NavigationStack {
            Form { content }
            .formStyle(.grouped)
            .navigationTitle(rule.name)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(isApplied ? "Done" : "Cancel", role: .cancel) { dismiss() }
                        .disabled(isApplied && plan == nil && failure == nil)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Mirror Now") {
                        isApplied = true
                        plan = nil
                        // Not tied to the sheet: a pass that began must not be cut short.
                        Task { await load(actions.run) }
                    }
                    .disabled(!rule.isEnabled || isApplied || failure != nil || plan?.isEmpty != false)
                }
            }
        }
        .presentationSizing(.form)
        .interactiveDismissDisabled(isApplied && plan == nil && failure == nil)
        .task { await load(actions.preview) }
    }

    private func load(_ pass: MirrorActions.Pass) async {
        do {
            plan = try await pass(rule)
        } catch {
            failure = error.localizedDescription
        }
    }

    private func counts(_ plan: MirrorPlan) -> some View {
        Section {
            LabeledContent(isApplied ? "Added" : "To add", value: plan.creates.count, format: .number)
            LabeledContent(isApplied ? "Changed" : "To change", value: plan.updates.count, format: .number)
            LabeledContent(isApplied ? "Removed" : "To remove", value: plan.deletes.count, format: .number)
        } footer: {
            Text(note)
        }
    }

    @ViewBuilder
    private func list(_ title: String, _ items: [MirrorPlan.Item]) -> some View {
        if !items.isEmpty {
            Section(title) {
                ForEach(items) { item in
                    // The range must not end before it starts, whatever the engine hands over.
                    let time = (item.start..<max(item.start, item.end)).formatted(date: .abbreviated, time: .shortened)
                    LabeledContent(item.title, value: time)
                }
            }
        }
    }
}

#Preview("Preview of a pass") {
    // The fake engine: a fixed plan, and nothing is written.
    let hour = 3_600.0
    let plan = MirrorPlan(
        creates: [
            MirrorPlan.Item(id: "1", title: "Busy", start: .now, end: .now + hour),
            MirrorPlan.Item(id: "2", title: "Busy", start: .now + hour * 3, end: .now + hour * 4),
        ],
        updates: [MirrorPlan.Item(id: "3", title: "Dentist", start: .now + hour * 24, end: .now + hour * 25)],
        deletes: [MirrorPlan.Item(id: "4", title: "Busy", start: .now - hour * 24, end: .now - hour * 23)]
    )
    MirrorPlanSheet(
        rule: MirrorRule(name: "Personal into Work", isEnabled: true),
        actions: MirrorActions(preview: { _ in plan }, run: { _ in plan })
    )
}
#endif

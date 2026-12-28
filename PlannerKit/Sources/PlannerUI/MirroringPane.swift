#if os(macOS)
import PlannerCore
import SwiftUI

/// The settings pane for mirroring: the rules, each with its switch, its editor and a preview of its next pass.
internal struct MirroringPane: View {
    internal let model: DayModel
    /// The engine; `nil` until it is connected, and then rules can be edited but not previewed or run.
    internal let actions: MirrorActions?
    @State private var editedRule: MirrorRule?
    @State private var previewedRule: MirrorRule?

    internal var body: some View {
        Form {
            Section {
                ForEach(model.mirrorRules, content: row)
                Button("New Rule…", systemImage: "plus") { editedRule = MirrorRule() }
            } footer: {
                Text("""
                    A rule copies the events of its source calendars into its target calendar. \
                    Switching a rule on lets Planner write to its target calendar. \
                    Mirroring runs only on this Mac, while Planner is open and the Mac is awake. \
                    Copies never carry attendees.
                    """)
                if actions == nil {
                    Text("This build cannot preview or run a rule yet.")
                }
            }
        }
        .formStyle(.grouped)
        .navigationTitle("Mirroring")
        // The fixtures have no saved state to keep rules in.
        .disabled(!model.showsRealData)
        .sheet(item: $editedRule) { MirrorRuleEditor(model: model, rule: $0) }
        .sheet(item: $previewedRule) { rule in
            if let actions {
                MirrorPlanSheet(rule: rule, actions: actions)
            }
        }
    }

    private func row(_ rule: MirrorRule) -> some View {
        let isComplete = rule.isComplete(calendars: model.calendars)
        return LabeledContent {
            if actions != nil {
                Button("Preview…") { previewedRule = rule }
                    .disabled(!isComplete)
                    .accessibilityHint("Shows what a pass would do, without writing")
            }
            Button("Edit…") { editedRule = rule }
            Toggle("Mirror \(rule.name)", isOn: isEnabled(rule))
                .labelsHidden()
                // A rule the engine would refuse can be switched off but not on.
                .disabled(!isComplete && !rule.isEnabled)
        } label: {
            Text(rule.name)
            Text(rule.summary(calendars: model.calendars))
        }
    }

    private func isEnabled(_ rule: MirrorRule) -> Binding<Bool> {
        Binding {
            rule.isEnabled
        } set: { isOn in
            var changed = rule
            changed.isEnabled = isOn
            model.save(changed)
        }
    }
}
#endif

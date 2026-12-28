import AIClient
import PlannerCore
import SwiftUI

/// The settings pane for the user's own API key: where it is kept, what is sent with it, and a test.
internal struct AISettingsPane: View {
    private static let promptHeight = 220.0

    internal let model: DayModel
    @AppStorage(ClaudeModel.defaultsKey)
    private var chosen = ClaudeModel.opus
    /// The user's wording of the rules; empty while they are the usual ones.
    @AppStorage(TextEntryPrompt.defaultsKey)
    private var ownRules = ""
    @AppStorage(SummaryPrompt.briefDefaultsKey)
    private var showsBrief = false
    @State private var key = APIKeyStore.read() ?? ""
    @State private var status: String?
    @State private var isTesting = false

    private var rules: Binding<String> {
        Binding {
            ownRules.isEmpty ? TextEntryPrompt.defaultRules : ownRules
        } set: { text in
            ownRules = text == TextEntryPrompt.defaultRules ? "" : text
        }
    }

    internal var body: some View {
        Form {
            Section {
                SecureField("Claude API Key", text: $key)
                    .onChange(of: key, save)
                Picker("Model", selection: $chosen) {
                    ForEach([ClaudeModel.opus, .sonnet, .haiku, .fable]) { Text($0.name).tag($0) }
                }
                LabeledContent {
                    Button("Test") {
                        Task { await test() }
                    }
                    .disabled(key.isEmpty || isTesting)
                } label: {
                    Text(status ?? "")
                }
            } footer: {
                Text(
                    """
                    New from Text sends the line you type, the current date and time, your time zone and locale, and \
                    the names of the calendars and reminder lists you can add to. It goes from this device straight \
                    to the Claude API of Anthropic, with your key and at your cost. New from Text sends nothing else \
                    from your calendars. The key is kept in your iCloud Keychain. Test sends a sample line the same way.
                    """
                )
            }
            brief
            prompt
        }
        .formStyle(.grouped)
        .navigationTitle("AI")
    }

    private var brief: some View {
        Section {
            Toggle("Morning Brief in the Agenda", isOn: $showsBrief)
        } header: {
            Text("Summaries")
        } footer: {
            Text(
                """
                The Summarise commands and the Morning Brief send the entries of the days they cover, as the \
                calendar set on screen shows them: titles, times, the names of their calendars and lists, \
                places, the name of a call's service, whether a reminder is done and whether an invitation \
                waits for your answer, with the day's forecast. Notes, invitees, links and hidden entries are \
                never sent. A Summarise command sends when you run it. The Morning Brief, when on, sends \
                today's entries once when the Agenda shows today, and again only after they change; the \
                brief is kept on this device.
                """
            )
        }
    }

    private var prompt: some View {
        Section {
            TextEditor(text: rules)
                .font(.callout.monospaced())
                .frame(minHeight: Self.promptHeight)
                .accessibilityLabel("Prompt")
            Button("Reset to Default") { ownRules = "" }
                .disabled(ownRules.isEmpty)
        } header: {
            Text("Prompt")
        } footer: {
            Text(
                """
                How the model is told to read your words. The current date and time, your time zone and \
                locale and the names of your calendars and lists are put before it, and the fields of the \
                answer are fixed, so keep their names as they are.
                """
            )
        }
    }

    private func save() {
        do {
            try APIKeyStore.save(key)
            status = nil
        } catch {
            status = "The key could not be saved: \(error.localizedDescription)"
        }
    }

    private func test() async {
        isTesting = true
        defer { isTesting = false }
        status = "Testing…"
        do {
            _ = try await model.entries(fromText: "Lunch tomorrow at 1pm", slot: nil)
            status = "The key works."
        } catch {
            status = error.localizedDescription
        }
    }
}

#Preview {
    AISettingsPane(model: DayModel())
}

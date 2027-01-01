import AIClient
import PlannerCore
import SwiftUI

/// The settings pane for reading text: which provider reads it, its key and model, what is sent, and a test.
internal struct AISettingsPane: View {
    private static let promptHeight = 220.0

    internal let model: DayModel
    @AppStorage(AIProvider.defaultsKey)
    private var provider = AIProvider.claude
    @AppStorage(ClaudeModel.defaultsKey)
    private var chosen = ClaudeModel.opus
    /// The user's wording of the rules; empty while they are the usual ones.
    @AppStorage(TextEntryPrompt.defaultsKey)
    private var ownRules = ""
    @AppStorage(SummaryPrompt.briefDefaultsKey)
    private var showsBrief = false
    @State private var key = APIKeyStore.read(for: .chosen) ?? ""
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
                fields
                LabeledContent {
                    Button("Test") {
                        Task { await test() }
                    }
                    .disabled(isTesting || (provider.needsKey ? key.isEmpty : provider.unavailability != nil))
                } label: {
                    Text(status ?? "")
                }
            } footer: {
                Text(
                    """
                    New from Text sends the line you type, the current date and time, your time zone and locale, and \
                    the names of the calendars and reminder lists you can add to. \(destination) New from Text \
                    sends nothing else from your calendars. Test sends a sample line the same way.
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

    @ViewBuilder private var fields: some View {
        Picker("Provider", selection: $provider) {
            ForEach([AIProvider.claude, .apple, .openAI, .openRouter, .gemini]) { Text($0.name).tag($0) }
        }
        .onChange(of: provider) {
            key = APIKeyStore.read(for: provider) ?? ""
            status = nil
        }
        if provider.needsKey {
            SecureField("API Key", text: $key)
                .onChange(of: key, save)
        } else {
            LabeledContent("Apple Intelligence", value: provider.unavailability ?? "Available")
        }
        if provider == .claude {
            Picker("Model", selection: $chosen) {
                ForEach([ClaudeModel.opus, .sonnet, .haiku, .fable]) { Text($0.name).tag($0) }
            }
        } else if provider.needsKey {
            AIModelField(provider: provider)
                .id(provider)
        }
    }

    private var destination: String {
        provider.needsKey
            ? """
            It goes from this device straight to the API of \(provider.name), with your key and at your cost. \
            Each provider has a key of its own, kept in your iCloud Keychain.
            """
            : "Apple Intelligence reads it on this device: nothing goes over the network and no key is needed."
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
        // Choosing another provider loads its key into the field, which is no edit to save.
        guard key != APIKeyStore.read(for: provider) ?? "" else {
            return
        }
        do {
            try APIKeyStore.save(key, for: provider)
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
            status = provider.needsKey ? "The key works." : "It works."
        } catch {
            status = error.localizedDescription
        }
    }
}

#Preview {
    AISettingsPane(model: DayModel())
}

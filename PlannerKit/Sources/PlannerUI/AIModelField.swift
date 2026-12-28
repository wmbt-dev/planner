import AIClient
import SwiftUI

/// The model of a provider that names its models freely: the usual ones to pick from, and a field for any other.
internal struct AIModelField: View {
    private let provider: AIProvider
    /// Empty while the model is the provider's usual one.
    @AppStorage private var model: String

    private var picked: Binding<String> {
        Binding {
            model.isEmpty ? provider.models.first ?? "" : model
        } set: { name in
            model = name
        }
    }

    internal var body: some View {
        Picker("Model", selection: picked) {
            ForEach(provider.models, id: \.self) { Text($0).tag($0) }
            if !model.isEmpty, !provider.models.contains(model) {
                Text(model).tag(model)
            }
        }
        TextField("Other Model", text: $model, prompt: Text(provider.models.first ?? ""))
            .autocorrectionDisabled()
            .font(.callout.monospaced())
    }

    internal init(provider: AIProvider) {
        self.provider = provider
        _model = AppStorage(wrappedValue: "", provider.modelDefaultsKey)
    }
}

#Preview {
    Form { AIModelField(provider: .openRouter) }
}

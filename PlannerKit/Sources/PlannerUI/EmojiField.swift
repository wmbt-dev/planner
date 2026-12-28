#if !os(macOS)
import SwiftUI
import UIKit

/// An unseen field that brings up the emoji keyboard while `isActive`, and hands on the emoji that is typed.
internal struct EmojiField: UIViewRepresentable {
    @MainActor
    internal final class Coordinator: NSObject {
        internal var parent: EmojiField

        internal init(parent: EmojiField) {
            self.parent = parent
        }

        @objc
        internal func changed(_ field: UITextField) {
            guard let typed = field.text?.last else {
                return
            }
            field.text = ""
            field.resignFirstResponder()
            parent.isActive = false
            parent.onPick(String(typed))
        }

        deinit {
            // Nothing to release; SwiftLint's required_deinit wants it stated.
        }
    }

    @Binding internal var isActive: Bool
    internal let onPick: (String) -> Void

    internal func makeCoordinator() -> Coordinator {
        Coordinator(parent: self)
    }

    internal func makeUIView(context: Context) -> UITextField {
        let field = EmojiTextField()
        field.keyboardType = EmojiTextField.emojiOnly
        field.tintColor = .clear
        field.textColor = .clear
        field.addTarget(context.coordinator, action: #selector(Coordinator.changed), for: .editingChanged)
        return field
    }

    internal func updateUIView(_ field: UITextField, context: Context) {
        context.coordinator.parent = self
        if isActive, !field.isFirstResponder {
            field.becomeFirstResponder()
        }
    }
}
#endif

#if !os(macOS)
import UIKit

/// A text field whose keyboard opens on the emoji.
internal final class EmojiTextField: UITextField {
    // shortcut: an undocumented keyboard type, falls back to the usual keyboard opened on emoji if it goes away
    private static let emojiOnlyRawValue = 124
    /// The keyboard with emoji only and no way back to letters, as Reminders has. UIKit has no name for it.
    internal static let emojiOnly = UIKeyboardType(rawValue: emojiOnlyRawValue) ?? .default

    // Empty: the system then does not bring back the keyboard that was last used here.
    override internal var textInputContextIdentifier: String? {
        ""
    }

    override internal var textInputMode: UITextInputMode? {
        UITextInputMode.activeInputModes.first { $0.primaryLanguage == "emoji" } ?? super.textInputMode
    }

    deinit {
        // Nothing to release; SwiftLint's required_deinit wants it stated.
    }
}
#endif

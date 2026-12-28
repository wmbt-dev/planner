#if os(macOS)
import AppKit
import SwiftUI

/// A plain text field that takes the keyboard as soon as it is on screen and reports Return, Tab and Escape.
/// SwiftUI's focus does not reach a field made by a click inside the canvas, which holds the focus itself.
internal struct DraftField: NSViewRepresentable {
    internal enum Key {
        case cancel
        case submit
        case tab
    }

    @MainActor
    internal final class Coordinator: NSObject, NSTextFieldDelegate {
        internal var parent: DraftField

        internal init(parent: DraftField) {
            self.parent = parent
        }

        internal func controlTextDidChange(_ notification: Notification) {
            if let field = notification.object as? NSTextField {
                parent.text = field.stringValue
            }
        }

        internal func control(_: NSControl, textView _: NSTextView, doCommandBy selector: Selector) -> Bool {
            switch selector {
            case #selector(NSResponder.insertNewline(_:)):
                parent.onKey(.submit)

            case #selector(NSResponder.insertTab(_:)):
                parent.onKey(.tab)

            case #selector(NSResponder.cancelOperation(_:)):
                parent.onKey(.cancel)

            default:
                return false
            }
            return true
        }

        deinit {
            // Nothing to release; SwiftLint's required_deinit wants it stated.
        }
    }

    private static let focusDelay = 50

    @Binding internal var text: String
    internal let placeholder: String
    internal let isEnabled: Bool
    internal let onKey: (Key) -> Void

    /// AppKit does not tell a text view that leaves the window under the pointer that the pointer has left it,
    /// and nothing else in the window sets the pointer: the I-beam would stay over the whole window.
    internal static func dismantleNSView(_: NSTextField, coordinator _: Coordinator) {
        NSCursor.arrow.set()
    }

    internal func makeCoordinator() -> Coordinator {
        Coordinator(parent: self)
    }

    internal func makeNSView(context: Context) -> NSTextField {
        let field = NSTextField(string: text)
        field.placeholderString = placeholder
        field.isBordered = false
        field.drawsBackground = false
        field.focusRingType = .none
        field.font = .boldSystemFont(ofSize: NSFont.systemFontSize)
        field.lineBreakMode = .byWordWrapping
        field.maximumNumberOfLines = 0
        field.cell?.wraps = true
        field.cell?.isScrollable = false
        field.delegate = context.coordinator
        Task {
            // Once it is in the window, and after the click that made it.
            try? await Task.sleep(for: .milliseconds(Self.focusDelay))
            field.window?.makeFirstResponder(field)
        }
        return field
    }

    /// As wide as offered and as tall as the wrapped text.
    internal func sizeThatFits(_ proposal: ProposedViewSize, nsView field: NSTextField, context _: Context) -> CGSize? {
        guard let width = proposal.width, width.isFinite, let cell = field.cell else {
            return nil
        }
        let bounds = NSRect(x: 0, y: 0, width: width, height: .greatestFiniteMagnitude)
        return CGSize(width: width, height: cell.cellSize(forBounds: bounds).height)
    }

    internal func updateNSView(_ field: NSTextField, context: Context) {
        context.coordinator.parent = self
        if field.stringValue != text {
            field.stringValue = text
        }
        if field.isEnabled != isEnabled {
            field.isEnabled = isEnabled
            if isEnabled {
                field.window?.makeFirstResponder(field)
            }
        }
    }
}
#endif

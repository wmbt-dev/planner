import PlannerCore
import SwiftUI
#if canImport(UIKit)
import UIKit
#else
import AppKit
#endif

/// Copy Title, Copy Summary and Copy Link, for the menu of an entry.
internal struct CopyEntryButtons: View {
    internal let entry: TimelineEntry
    internal let model: DayModel

    internal var body: some View {
        Button("Copy Title", systemImage: "doc.on.doc") { Self.copy(entry.title) }
        Button("Copy Summary", systemImage: "doc.plaintext") {
            // The notes are not in the entry: they are read from the calendar, which changes nothing.
            Task { Self.copy(await model.details(of: entry).summary(callURL: entry.callURL)) }
        }
        // The link that opens the entry in the app, see `EntryLink`.
        Button("Copy Link", systemImage: "link") {
            Task {
                if let url = await model.link(to: entry) {
                    Self.copy(url.absoluteString)
                }
            }
        }
    }

    /// Puts `text` on the clipboard; also for the reminders of a list.
    @MainActor
    internal static func copy(_ text: String) {
        #if canImport(UIKit)
        UIPasteboard.general.string = text
        #else
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(text, forType: .string)
        #endif
    }
}

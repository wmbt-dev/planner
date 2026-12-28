import PlannerCore
import SwiftUI

/// Asks before an entry is deleted, see `DayModel.delete(_:)`; for a repeating event also how much of the series.
/// Asks the same of changes to a repeating event, see `DayModel.saveOnClose`.
internal struct EntryDeletion: ViewModifier {
    internal let model: DayModel
    @State private var failure: String?

    private var isAsking: Binding<Bool> {
        Binding {
            model.deleting != nil
        } set: { isAsking in
            if !isAsking {
                model.deleting = nil
            }
        }
    }

    private var isAskingSeries: Binding<Bool> {
        Binding {
            model.savingSeries != nil
        } set: { isAsking in
            if !isAsking {
                model.savingSeries = nil
            }
        }
    }

    private var hasFailed: Binding<Bool> {
        Binding {
            failure != nil
        } set: { hasFailed in
            if !hasFailed {
                failure = nil
            }
        }
    }

    internal func body(content: Content) -> some View {
        content
            .confirmationDialog(
                "Delete “\(model.deleting?.entry.title ?? "")”?",
                isPresented: isAsking,
                titleVisibility: .visible
            ) {
                if let deleting = model.deleting {
                    if deleting.isRepeating, deleting.entry.kind == .event {
                        Button("Delete This Event Only", role: .destructive) { remove(deleting.entry, .thisEvent) }
                        Button("Delete All Future Events", role: .destructive) { remove(deleting.entry, .futureEvents) }
                    } else {
                        Button("Delete", role: .destructive) { remove(deleting.entry, .thisEvent) }
                    }
                }
            }
            .confirmationDialog(
                "Save changes to “\(model.savingSeries?.entry.title ?? "")”?",
                isPresented: isAskingSeries,
                titleVisibility: .visible
            ) {
                if let saving = model.savingSeries {
                    Button("Save for This Event Only") {
                        model.commit(saving.draft, over: saving.entry, span: .thisEvent)
                    }
                    Button("Save for All Future Events") {
                        model.commit(saving.draft, over: saving.entry, span: .futureEvents)
                    }
                    Button("Discard Changes", role: .cancel) {
                        // A move goes back to where the event is.
                        model.edits[saving.entry.id]?.interval = nil
                        model.savingSeries = nil
                    }
                }
            } message: {
                Text("This is a repeating event.")
            }
            .alert("The entry could not be deleted.", isPresented: hasFailed) {
                Button("OK", role: .cancel) { failure = nil }
            } message: {
                Text(failure ?? "")
            }
    }

    private func remove(_ entry: TimelineEntry, _ span: EntryDetails.Span) {
        Task {
            do {
                try await model.remove(entry, span: span)
            } catch {
                failure = error.localizedDescription
            }
        }
    }
}

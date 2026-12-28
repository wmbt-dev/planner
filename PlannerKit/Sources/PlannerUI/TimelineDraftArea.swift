import PlannerCore
import SwiftUI

/// A new event started by a click on the grid, typed where it will be. With an API key the language model
/// reads the words once the typing pauses, a wombat in the corner of the block meanwhile, and the block shows
/// what it read. Return adds it; Tab opens the full editor beside it; Escape gives it up.
internal struct TimelineDraftArea: View {
    private static let cornerRadius = 8.0
    private static let lineWidth = 2.0
    private static let fillOpacity = 0.15
    private static let padding = 8.0
    private static let minHeight = 26.0
    private static let placeholder = "New Event"
    private static let symbolSide = 18.0

    internal let model: DayModel
    internal let drag: TimelineDrag
    internal let scale: DayScale
    internal let day: DateInterval

    @Environment(\.calendar)
    private var calendar
    @State private var text = ""
    @State private var isBusy = false
    @State private var isReading = false
    /// What the language model read, and the words it read it in.
    @State private var read: (text: String, entries: [ParsedEntry])?
    @State private var failure: String?
    @State private var showsEditor = false
    @State private var tint: Color?
    @FocusState private var isTyping: Bool

    internal var body: some View {
        if let slot = drag.draft, day.contains(slot.start) {
            VStack(alignment: .leading, spacing: 0) {
                field(for: slot)
                if let read {
                    Text(read.entries.map(\.draft.summary).joined(separator: "\n"))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                if let failure {
                    Text(failure)
                        .font(.caption)
                        .foregroundStyle(.red)
                }
            }
            .padding(Self.padding)
            .frame(maxWidth: .infinity, alignment: .topLeading)
            .frame(minHeight: max(scale.height(for: slot.duration), Self.minHeight), alignment: .topLeading)
            .background {
                RoundedRectangle(cornerRadius: Self.cornerRadius)
                    .fill(.tint.opacity(Self.fillOpacity))
                    .strokeBorder(.tint, lineWidth: Self.lineWidth)
            }
            .overlay(alignment: .bottomTrailing) {
                if isBusy || isReading {
                    WombatThinking()
                        .padding(Self.padding)
                }
            }
            #if !os(macOS)
            // No Tab or Escape key by touch: buttons under the block.
            .overlay(alignment: .bottomTrailing) {
                HStack {
                    button("Cancel", systemImage: "xmark") { close() }
                    button("Details", systemImage: "square.and.pencil") { showsEditor = true }
                }
                .buttonBorderShape(.circle)
                .buttonStyle(.borderedProminent)
                .controlSize(.small)
                .fixedSize()
                .alignmentGuide(.bottom) { $0[.top] - Self.padding }
            }
            #endif
            // The colour of the calendar or list it would go to.
            .tint(tint)
            .task(id: read?.text) { tint = await color(in: slot) }
            .offset(y: scale.offset(for: slot.start))
            .preference(key: IsDraftingKey.self, value: true)
            .task(id: text) { await readLive(at: slot.start) }
            .popover(isPresented: $showsEditor, arrowEdge: .trailing) {
                EntryEditor(model: model, draft: current(in: slot))
            }
            .onChange(of: showsEditor) { _, isShown in
                if !isShown {
                    close()
                }
            }
        }
    }

    @ViewBuilder
    private func field(for slot: DateInterval) -> some View {
        #if os(macOS)
        DraftField(text: $text, placeholder: Self.placeholder, isEnabled: !isBusy) { key in
            switch key {
            case .cancel:
                close()

            case .submit:
                Task { await add(in: slot) }

            case .tab:
                showsEditor = true
            }
        }
        #else
        TextField(Self.placeholder, text: $text, axis: .vertical)
            .textFieldStyle(.plain)
            .font(.callout.weight(.semibold))
            .focused($isTyping)
            .disabled(isBusy)
            .onAppear { isTyping = true }
            .submitLabel(.done)
            .onSubmit {
                Task { await add(in: slot) }
            }
        #endif
    }

    /// A round button with its symbol in a square, so that two of them are the same size.
    private func button(_ title: LocalizedStringKey, systemImage: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: systemImage)
                .frame(width: Self.symbolSide, height: Self.symbolSide)
                .accessibilityLabel(title)
        }
    }

    private func event(in slot: DateInterval) -> EventDraft {
        var event = EventDraft(start: slot.start, end: slot.end, calendar: calendar)
        event.title = text
        return event
    }

    /// What Tab opens the editor with: the first entry read in these words, or else the words as the title.
    private func current(in slot: DateInterval) -> EntryDraft {
        guard let read, read.text == text, let first = read.entries.first else {
            return .event(event(in: slot))
        }
        return model.placed(first, in: event(in: slot))
    }

    private func color(in slot: DateInterval) async -> Color? {
        let targetID: String? = switch current(in: slot) {
        case .event(let event):
            await model.withCalendar(event).calendarID

        case .reminder(let reminder):
            await model.withList(reminder).listID
        }
        return model.calendars.first { $0.id == targetID }.map { Color(hex: $0.colorHex) }
    }

    /// Reads the words once the typing has paused, and moves the block to the time they name on this day.
    private func readLive(at slot: Date) async {
        guard model.readsText, !isBusy, !showsEditor else {
            return
        }
        let words = text
        isReading = words.trimmingCharacters(in: .whitespaces).count >= DayModel.liveLength
        let result = await model.liveEntries(fromText: words, slot: slot)
        guard !Task.isCancelled else {
            return
        }
        isReading = false
        switch result {
        case .success(let entries):
            failure = nil
            read = (words, entries)
            if case .event(let event) = entries.first?.draft, entries.first?.problems.contains(.noDate) == false,
               !event.isAllDay, day.contains(event.start), event.end > event.start {
                drag.draft = DateInterval(start: event.start, end: event.end)
            }

        case .failure(let error):
            failure = error.localizedDescription

        case nil:
            break
        }
    }

    private func add(in slot: DateInterval) async {
        isBusy = true
        do {
            if text.allSatisfy(\.isWhitespace) {
                // Nothing typed: the event of the placeholder, with nothing to read.
                var plain = event(in: slot)
                plain.title = Self.placeholder
                try await model.save(.event(await model.withCalendar(plain)), over: nil, span: .thisEvent)
                close()
                isBusy = false
                return
            }
            let entries = read.flatMap { $0.text == text ? $0.entries : nil } ?? []
            try await model.addFromGrid(event(in: slot), read: entries)
            close()
        } catch {
            failure = error.localizedDescription
        }
        isBusy = false
        isTyping = true
    }

    private func close() {
        text = ""
        failure = nil
        read = nil
        isReading = false
        drag.draft = nil
    }
}

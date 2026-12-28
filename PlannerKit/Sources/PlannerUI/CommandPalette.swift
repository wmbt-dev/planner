import PlannerCore
import SwiftUI

/// The command palette: a floating panel with a search field over the commands that can run now.
/// Arrow keys, or Control with J and K (or N and P), move the highlight; Return runs the highlighted command,
/// Escape closes.
internal struct CommandPalette: View {
    private static let width = 640.0
    private static let listHeight = 380.0
    private static let cornerRadius = 22.0
    private static let rowPadding = 7.0
    private static let inset = 8.0
    private static let halfInset = 4.0
    private static let iconGap = 10.0

    internal let commands: [PaletteCommand]
    /// Reads typed text as a new entry and opens it; `nil` without an API key, and then the palette offers none.
    internal let reader: DayModel?
    /// Closes the palette; takes the command the user picked, or `nil` when they left without one.
    internal let onDone: (PaletteCommand?) -> Void
    /// Puts a day on screen.
    internal let onGoTo: (Date) -> Void
    /// Go to Date was picked: the field now takes the date, and Return goes there.
    @State private var isTypingDate = false
    /// A Summarise command was picked: its answer stands in the place of the list.
    @State private var summarising: SummaryScope?
    @AppStorage(ShortcutMap.defaultsKey)
    private var stored = Data()
    @State private var query = ""
    /// The command Return runs; the first one until the user moves.
    @State private var moved: PaletteCommand?
    /// What the typed text was read as, or why not, while "New from Text" is highlighted.
    @State private var reading: Result<[ParsedEntry], any Error>?
    /// Why what was read could not be added.
    @State private var addFailure: String?
    @State private var isAdding = false
    /// Return came before the answer: the editor opens as soon as it is there.
    @State private var opensWhenRead = false
    @FocusState private var isSearching: Bool

    /// The commands under their headings; one list, best match first, once something is typed.
    private var sections: [(title: String, commands: [PaletteCommand])] {
        if isTypingDate {
            return [("Go to Date", [.goToDate])]
        }
        guard query.trimmingCharacters(in: .whitespaces).isEmpty else {
            let results = [("Results", paletteCommands(commands, matching: query))].filter { !$0.1.isEmpty }
            let canRead = reader != nil && query.count >= DayModel.liveLength
            return results + (canRead ? [("New from Text", [PaletteCommand.newFromText(query)])] : [])
        }
        var titles: [String] = []
        for command in commands where !titles.contains(command.group) {
            titles.append(command.group)
        }
        return titles.map { title in (title, commands.filter { $0.group == title }) }
    }

    /// What Return does with the typed date.
    private var dateTitle: String {
        paletteDate(from: query).map { "Go to " + $0.formatted(date: .complete, time: .omitted) } ?? "Type a date"
    }

    private var matches: [PaletteCommand] {
        sections.flatMap(\.commands)
    }

    private var highlighted: PaletteCommand? {
        moved.flatMap { matches.contains($0) ? $0 : nil } ?? matches.first
    }

    internal var body: some View {
        VStack(spacing: 0) {
            field
            Divider()
            if let summarising, let reader {
                PaletteSummary(scope: summarising, model: reader)
            } else {
                list
            }
            Divider()
            PaletteFooter(title: summarising == nil ? "Run Command" : "Done")
        }
        .frame(maxWidth: Self.width)
        .clipShape(.rect(cornerRadius: Self.cornerRadius))
        .glassEffect(.regular, in: .rect(cornerRadius: Self.cornerRadius))
        // Only the highlighted text is sent, and only after a pause in the typing.
        .task(id: highlighted == .newFromText(query) ? query : "") {
            reading = nil
            reading = await reader?.liveEntries(fromText: query, slot: nil)
            if opensWhenRead, case let .success(entries) = reading {
                use(entries)
            }
        }
    }

    private var field: some View {
        HStack(spacing: Self.iconGap) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(.secondary)
                .accessibilityHidden(true)
            TextField(isTypingDate ? "A date, like 14 Feb or next Friday" : "Search for commands…", text: $query)
                .textFieldStyle(.plain)
                .autocorrectionDisabled()
                .focused($isSearching)
                .onAppear { isSearching = true }
                .onChange(of: query) {
                    moved = nil
                    summarising = nil
                    opensWhenRead = false
                    addFailure = nil
                }
                .onKeyPress(.escape) {
                    leave()
                    return .handled
                }
                .onSubmit {
                    if summarising != nil {
                        onDone(nil)
                    } else if let highlighted {
                        pick(highlighted)
                    }
                }
        }
        .font(.title2)
        .padding()
        // Shortcuts and not key presses: a text field with text in it keeps the arrow keys to itself.
        .background {
            Group {
                Button("Next Command") { move(by: 1) }
                    .keyboardShortcut(.downArrow, modifiers: [])
                Button("Previous Command") { move(by: -1) }
                    .keyboardShortcut(.upArrow, modifiers: [])
                // As in vi and Emacs, with Control: the plain letters go into the field.
                ForEach(["j", "n"], id: \.self) { key in
                    Button("Next Command") { move(by: 1) }
                        .keyboardShortcut(KeyEquivalent(Character(key)), modifiers: .control)
                }
                ForEach(["k", "p"], id: \.self) { key in
                    Button("Previous Command") { move(by: -1) }
                        .keyboardShortcut(KeyEquivalent(Character(key)), modifiers: .control)
                }
            }
            .opacity(0)
            .accessibilityHidden(true)
        }
        #if os(macOS)
        // A text field takes Escape for itself on the Mac.
        .onExitCommand { leave() }
        #endif
    }

    private var list: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 0) {
                    ForEach(sections, id: \.title) { section in
                        heading(section.title)
                        ForEach(section.commands, id: \.self) { command in
                            row(command)
                                .id(command)
                        }
                    }
                    if matches.isEmpty {
                        WombatEmptyState(.noResults, isRow: true)
                            .foregroundStyle(.secondary)
                            .frame(maxWidth: .infinity)
                            .padding()
                    }
                }
                .padding(Self.inset)
                // New rows for each query: a row kept from the list before it did not show the highlight.
                .id(query)
            }
            .scrollBounceBehavior(.basedOnSize)
            .frame(maxHeight: Self.listHeight)
            .fixedSize(horizontal: false, vertical: true)
            .onChange(of: moved) {
                if let moved {
                    proxy.scrollTo(moved)
                }
            }
        }
    }

    /// What the highlighted text was read as, for its row.
    private var preview: String {
        if let addFailure {
            return addFailure
        }
        return switch reading {
        case let .success(entries):
            entries.map { [$0.draft.summary, $0.note].compactMap(\.self).joined(separator: " · ") }
                .joined(separator: "\n")

        case let .failure(error):
            error.localizedDescription

        case nil:
            "Reading…"
        }
    }

    private func heading(_ title: String) -> some View {
        Text(title)
            .font(.caption.weight(.semibold))
            .foregroundStyle(.secondary)
            .padding(.horizontal, Self.rowPadding)
            .padding(.top, Self.inset)
            .padding(.bottom, Self.halfInset)
    }

    private func row(_ command: PaletteCommand) -> some View {
        let isHighlighted = command == highlighted
        let shortcut: String? = if !Device.isPhone, case let .shortcut(shortcutCommand) = command {
            ShortcutMap(data: stored)[shortcutCommand].label
        } else {
            nil
        }
        return PaletteRow(
            command: command,
            title: isTypingDate ? dateTitle : command.title,
            detail: isHighlighted && command == .newFromText(query) ? preview : nil,
            shortcut: shortcut,
            isHighlighted: isHighlighted,
            isBusy: isHighlighted && (reading == nil || isAdding)
        ) { pick(command) }
    }

    /// Adds what was read as it is. One entry with something to check opens in the editor instead, and
    /// several with something to check stay in the palette, where the preview says what.
    private func use(_ entries: [ParsedEntry]) {
        opensWhenRead = false
        if entries.count == 1, let entry = entries.first, entry.note != nil {
            reader?.newEntry = entry.draft
            onDone(nil)
        } else if !isAdding, entries.allSatisfy({ $0.note == nil }) {
            isAdding = true
            Task {
                do {
                    try await reader?.add(entries)
                    onDone(nil)
                } catch {
                    addFailure = error.localizedDescription
                    isAdding = false
                }
            }
        }
    }

    /// Runs a command; text opens in the editor once it is read, which highlighting it starts.
    private func pick(_ command: PaletteCommand) {
        if case let .summarise(scope) = command {
            summarising = scope
            return
        }
        if command == .goToDate {
            // The first pick turns the field into the date's; the second goes there, once it reads as a date.
            guard isTypingDate else {
                isTypingDate = true
                query = ""
                return
            }
            guard let date = paletteDate(from: query) else {
                return
            }
            onGoTo(date)
        }
        guard case .newFromText = command else {
            onDone(command)
            return
        }
        if command == highlighted, case let .success(entries) = reading {
            use(entries)
        } else {
            moved = command
            opensWhenRead = true
        }
    }

    /// Escape: back to the commands from a date, and out of the palette from the commands.
    private func leave() {
        if summarising != nil || isTypingDate {
            summarising = nil
            isTypingDate = false
            query = ""
        } else {
            onDone(nil)
        }
    }

    private func move(by steps: Int) {
        let index = highlighted.flatMap(matches.firstIndex) ?? 0
        if !matches.isEmpty {
            moved = matches[min(max(index + steps, 0), matches.count - 1)]
        }
    }
}

#Preview {
    CommandPalette(
        commands: paletteCommands(
            sets: Fixtures.sets,
            currentSetID: nil,
            showsHidden: false,
            showsCompleted: false,
            entry: nil
        ),
        reader: nil,
        onDone: { _ in
            // Nothing runs in a preview.
        },
        onGoTo: { _ in
            // Nor goes anywhere.
        }
    )
}

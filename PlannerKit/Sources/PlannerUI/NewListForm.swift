import PlannerCore
import SwiftUI

/// Name and colour of a new reminder list, or of the one being changed, in a popover of the Reminders view,
/// which is a sheet on iPhone.
internal struct NewListForm: View {
    private static let spacing = 14.0
    private static let swatch = 26.0
    private static let minWidth = 260.0
    private static let pickerDelay = 150
    /// The least a popover on iPad gives the form.
    private static let popoverWidth = 340.0
    private static let popoverHeight = 360.0
    private static let symbolColumns = 6

    internal let model: DayModel
    /// The list being changed; `nil` for a new one.
    private let listID: String?
    @State private var draft: ReminderListDraft
    @Environment(\.dismiss)
    private var dismiss
    @FocusState private var isPickingEmoji: Bool
    @State private var showsSymbols = false
    @State private var showsEmojiKeyboard = false

    private var swatches: some View {
        HStack {
            ForEach(ReminderListDraft.tints) { tint in
                let isPicked = draft.colorHex == tint.hex
                Button {
                    draft.colorHex = tint.hex
                } label: {
                    Circle()
                        .fill(Color(hex: tint.hex))
                        .frame(width: Self.swatch, height: Self.swatch)
                        .overlay {
                            if isPicked {
                                Image(systemName: "checkmark")
                                    .font(.caption.bold())
                                    .foregroundStyle(.white)
                            }
                        }
                }
                .buttonStyle(.plain)
                .accessibilityLabel(tint.name)
                .accessibilityAddTraits(isPicked ? .isSelected : [])
            }
        }
    }

    /// What was typed as an emoji; its last character is the list's symbol.
    private var emoji: Binding<String> {
        Binding {
            draft.symbolName.flatMap { $0.allSatisfy(\.isASCII) ? nil : $0 } ?? ""
        } set: { typed in
            if let last = typed.last, !last.isASCII {
                draft.symbolName = String(last)
            } else if typed.isEmpty {
                draft.symbolName = nil
            }
        }
    }

    /// Opens the emoji picker, which types into the field hidden under the button. Ringed while the symbol of
    /// the list is an emoji.
    private var emojiButton: some View {
        Button {
            #if os(macOS)
            isPickingEmoji = true
            Task {
                // Once the field has the keyboard, so the picker types into it.
                try? await Task.sleep(for: .milliseconds(Self.pickerDelay))
                NSApp.orderFrontCharacterPalette(nil)
            }
            #else
            showsEmojiKeyboard = true
            #endif
        } label: {
            Group {
                if emoji.wrappedValue.isEmpty {
                    Image(systemName: "face.smiling.inverse")
                        .foregroundStyle(.secondary)
                } else {
                    Text(emoji.wrappedValue)
                }
            }
            .font(.title3)
            .modifier(IconChoice(isPicked: !emoji.wrappedValue.isEmpty))
            .background(.quaternary, in: .circle)
            .accessibilityLabel("Emoji")
        }
        .buttonStyle(.plain)
        .help("Pick an emoji, which goes in front of the list's name")
        .background {
            #if os(macOS)
            TextField("", text: emoji)
                .focused($isPickingEmoji)
                .frame(width: 1, height: 1)
                .opacity(0)
                .accessibilityHidden(true)
            #else
            EmojiField(isActive: $showsEmojiKeyboard) { emoji.wrappedValue = $0 }
                .frame(width: 1, height: 1)
                .accessibilityHidden(true)
            #endif
        }
    }

    /// Opens the symbols to pick from. Ringed while the symbol of the list is one of them.
    private var symbolButton: some View {
        let picked = draft.symbolName.flatMap { $0.allSatisfy(\.isASCII) ? $0 : nil }
        return Button {
            showsSymbols = true
        } label: {
            Image(systemName: picked ?? "list.bullet")
                .font(.title3)
                .foregroundStyle(.white)
                .modifier(IconChoice(isPicked: emoji.wrappedValue.isEmpty))
                .background(.secondary, in: .circle)
                .accessibilityLabel("Symbol")
        }
        .buttonStyle(.plain)
        .help("Pick a symbol, which only this app shows")
        .popover(isPresented: $showsSymbols) { symbols }
    }

    /// Emoji or symbol, as in Reminders.
    private var icon: some View {
        HStack(spacing: Self.spacing) {
            Text("Icon")
                .foregroundStyle(.secondary)
            Spacer()
            emojiButton
            symbolButton
        }
    }

    /// The symbols to pick from; the first stands for the usual one.
    private var symbols: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.fixed(Self.swatch)), count: Self.symbolColumns)) {
            ForEach([nil] + ListSymbols.names.map(Optional.some), id: \.self) { symbol in
                let isPicked = draft.symbolName == symbol
                Button {
                    draft.symbolName = symbol
                    showsSymbols = false
                } label: {
                    Image(systemName: symbol ?? "list.bullet")
                        .frame(width: Self.swatch, height: Self.swatch)
                        .foregroundStyle(isPicked ? AnyShapeStyle(.white) : AnyShapeStyle(.secondary))
                        .background(isPicked ? Color(hex: draft.colorHex) : .clear, in: .circle)
                        .accessibilityLabel((symbol ?? "list").replacing(".", with: " "))
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(isPicked ? .isSelected : [])
            }
        }
        .padding()
        .presentationCompactAdaptation(.popover)
    }

    #if os(macOS)
    internal var body: some View {
        VStack(alignment: .leading, spacing: Self.spacing) {
            TextField("List Name", text: $draft.name)
                .textFieldStyle(.roundedBorder)
                .onSubmit(add)
            swatches
            icon
            HStack {
                Button("Cancel", role: .cancel) { dismiss() }
                    .buttonStyle(.bordered)
                Spacer()
                Button(listID == nil ? "Add List" : "Save", action: add)
                    .buttonStyle(.borderedProminent)
                    .keyboardShortcut(.defaultAction)
                    .disabled(!draft.isValid)
            }
        }
        .padding()
        .frame(width: Self.minWidth)
    }
    #else
    /// By touch a form with its buttons in the bar: a sheet on iPhone, a popover on iPad.
    internal var body: some View {
        NavigationStack {
            Form {
                TextField("List Name", text: $draft.name)
                    .onSubmit(add)
                Section("Colour") { swatches }
                Section { icon }
            }
            .navigationTitle(listID == nil ? "New List" : "Edit List")
            .toolbarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel", role: .cancel) { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(listID == nil ? "Add" : "Save", action: add)
                        .disabled(!draft.isValid)
                }
            }
        }
        .frame(minWidth: Self.popoverWidth, minHeight: Self.popoverHeight)
        .presentationDetents([.medium])
    }
    #endif

    /// For a new list, or with `list` for changing that one.
    internal init(model: DayModel, list: CalendarInfo?) {
        self.model = model
        listID = list?.id
        var start = ReminderListDraft()
        if let list {
            // An emoji the name starts with is the symbol, and not typed as part of the name.
            let parts = ReminderListName.parts(of: list.name)
            start.name = parts.title
            start.colorHex = list.colorHex
            start.symbolName = parts.emoji ?? model.remindersPane.listSymbols[list.id]
        }
        _draft = State(initialValue: start)
    }

    private func add() {
        guard draft.isValid else {
            return
        }
        if let listID {
            model.saveList(draft, over: listID)
        } else {
            model.addList(draft)
        }
        dismiss()
    }
}

#Preview {
    NewListForm(model: DayModel(), list: nil)
}

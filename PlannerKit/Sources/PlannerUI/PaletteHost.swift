import PlannerCore
import SwiftUI

/// Presents the command palette over the planner window and runs what the user picks in it.
internal struct PaletteHost: ViewModifier {
    private static let topInset = 60.0

    @Binding internal var isPresented: Bool
    internal let model: DayModel
    /// Runs a command that has a shortcut, as the menu bar does.
    internal let perform: PerformCommandKey.Value
    /// Opens the settings where they are a sheet of the window; the Mac opens its settings window instead.
    internal let onSettings: () -> Void
    @Environment(\.openURL)
    private var openURL

    #if os(macOS)
    @Environment(\.openSettings)
    private var openSettings
    #endif

    private var commands: [PaletteCommand] {
        // The days on screen: the model edits only entries of those.
        let entry = paletteEntry(
            selected: model.selectedEntry,
            among: model.shownDays.flatMap { model.visible(on: $0) },
            now: .now
        )
        return paletteCommands(
            sets: model.sets,
            currentSetID: model.effectiveSet?.id,
            showsHidden: model.showsHidden,
            showsCompleted: model.showsCompleted,
            entry: entry
        // Like New from Text, only with a key to ask with.
        ) + (model.readsText ? SummaryScope.allCases.map(PaletteCommand.summarise) : [])
    }

    internal func body(content: Content) -> some View {
        content
            // Over the window and not a sheet: a panel near the top, which a click beside it closes.
            .overlay(alignment: .top) {
                if isPresented {
                    Color.clear
                        .contentShape(.rect)
                        .onTapGesture { isPresented = false }
                        .accessibilityHidden(true)
                    CommandPalette(
                        commands: commands,
                        reader: model.readsText ? model : nil,
                        onDone: { command in
                            isPresented = false
                            if let command {
                                run(command)
                            }
                        },
                        onGoTo: { model.show($0) }
                    )
                    .padding(.horizontal)
                    .padding(.top, Self.topInset)
                }
            }
    }

    private func run(_ command: PaletteCommand) {
        switch command {
        case let .join(entry):
            if let url = entry.callURL {
                openURL(url)
            }

        case .newReminderList:
            model.startNewList()

        case .openSettings:
            #if os(macOS)
            openSettings()
            #else
            onSettings()
            #endif

        case let .showCompleted(shows):
            model.showsCompleted = shows

        case let .showHidden(shows):
            model.showsHidden = shows

        case let .shortcut(shortcutCommand):
            perform(shortcutCommand)

        case let .switchSet(set):
            model.activeSetID = set.id
            // As in the set menu: a pick by hand overrides an active Focus filter.
            model.focusSetID = nil

        // The palette goes to a date, opens what it read from text and shows a summary itself.
        case .delete, .edit, .goToDate, .newFromText, .setHidden, .summarise, .toggleCompleted:
            change(command)
        }
    }

    /// The commands that act on one entry.
    private func change(_ command: PaletteCommand) {
        switch command {
        case let .delete(entry):
            Task { await model.delete(entry.id) }

        case let .edit(entry):
            model.edit(entry.id)

        case let .setHidden(isHidden, entry):
            model.setHidden(isHidden, for: entry.id)

        case let .toggleCompleted(entry):
            model.toggleCompleted(entry.id)

        default:
            break
        }
    }
}

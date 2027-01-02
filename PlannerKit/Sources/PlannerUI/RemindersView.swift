import PlannerCore
import SwiftUI

/// The reminders of the set in effect, with or without a date: one list at a time under tiles that switch it, or
/// as pages, see `RemindersPages`.
internal struct RemindersView: View {
    private static let spacing = 6.0
    private static let padding = 16.0

    @Bindable internal var model: DayModel
    /// Written by `RemindersMenu`.
    @AppStorage("remindersPages")
    private var showsPages = false

    internal var body: some View {
        let sections = model.reminderLists
        Group {
            if let linked = model.remindersPane.linked {
                LinkedReminders(model: model, sections: sections, event: linked.event, ids: linked.ids)
            } else if showsPages {
                RemindersPages(model: model, sections: sections)
            } else {
                tiled(sections)
            }
        }
        // The other layout may show another page: the tag filter goes, as when the page changes in a layout.
        .onChange(of: showsPages) { model.remindersPane.tagFilter = nil }
        .overlay {
            if sections.isEmpty {
                WombatEmptyState(model.showsCompleted ? .nothingPlanned : .allDone)
                    .allowsHitTesting(false)
            }
        }
        // Again when a page with another Show Completed opens: the completed ones are read only where they show.
        .task(id: "\(model.reloads) \(model.showsCompletedReminders)") { await model.loadReminders() }
    }

    private func tiled(_ sections: [ReminderSection]) -> some View {
        let pages = ReminderPage.gathered(from: sections)
            + ReminderPage.lists(from: sections, symbols: model.remindersPane.listSymbols)
        let shown = pages.first { $0.scope == model.remindersPane.tileScope } ?? pages.first
        return VStack(alignment: .leading, spacing: 0) {
            header(of: shown)
            tiles(pages, shown: shown?.scope)
            if let shown {
                NewReminderRow(model: model, scope: shown.scope)
            }
            ReminderList {
                if let shown {
                    ReminderGroupsView(model: model, sections: sections, scope: shown.scope)
                }
            }
        }
    }

    private func header(of shown: ReminderPage?) -> some View {
        HStack {
            Text(shown?.title ?? "Reminders")
                .font(.title.bold())
                .lineLimit(1)
                .accessibilityAddTraits(.isHeader)
            Spacer()
            RemindersMenu(model: model)
        }
        .padding(.horizontal, Self.padding)
    }

    private func tiles(_ pages: [ReminderPage], shown: ReminderScope?) -> some View {
        ScrollView(.horizontal) {
            // Two rows of tiles, however many pages there are.
            LazyHGrid(rows: [GridItem(.flexible()), GridItem(.flexible())], spacing: Self.spacing) {
                ForEach(pages) { page in
                    ReminderListTile(page: page, isSelected: page.scope == shown) {
                        model.remindersPane.tileScope = page.scope
                    }
                    .modifier(ListReorder(model: model, scope: page.scope))
                }
            }
            .padding([.horizontal, .top], Self.padding)
        }
        .scrollIndicators(.hidden)
        .fixedSize(horizontal: false, vertical: true)
    }
}

#Preview {
    RemindersView(model: DayModel())
}

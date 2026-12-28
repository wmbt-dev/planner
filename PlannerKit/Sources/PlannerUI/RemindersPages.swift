import PlannerCore
import SwiftUI

/// The Reminders view as pages: an index of Today, Upcoming, Anytime and the lists, and behind each its reminders
/// under headings.
internal struct RemindersPages: View {
    private static let rowSpacing = 2.0
    private static let padding = 16.0
    private static let headingSpacing = 14.0

    internal let model: DayModel
    internal let sections: [ReminderSection]

    internal var body: some View {
        let gathered = ReminderPage.gathered(from: sections)
        let lists = ReminderPage.lists(from: sections, symbols: model.remindersPane.listSymbols)
        // A list that is gone leads back to the index.
        let page = (gathered + lists).first { $0.scope == model.remindersPane.scope }
        VStack(alignment: .leading, spacing: 0) {
            header(of: page)
            if let page {
                NewReminderRow(model: model, scope: page.scope)
            }
            ScrollView {
                LazyVStack(alignment: .leading, spacing: Self.rowSpacing) {
                    if let page {
                        ReminderGroupsView(model: model, sections: sections, scope: page.scope)
                    } else {
                        ForEach(gathered) { row(to: $0) }
                        Divider()
                            .padding(.vertical, Self.headingSpacing)
                        ForEach(lists) { row(to: $0) }
                    }
                }
                .padding(Self.padding)
            }
        }
    }

    private func row(to page: ReminderPage) -> some View {
        ReminderPageRow(page: page) { model.remindersPane.scope = page.scope }
            .modifier(ListReorder(model: model, scope: page.scope))
    }

    private func header(of page: ReminderPage?) -> some View {
        HStack {
            if let page {
                Button("Back", systemImage: "chevron.left") { model.remindersPane.scope = nil }
                    .labelStyle(.iconOnly)
                    .buttonStyle(.plain)
                    .font(.title3)
                ListSymbol(name: page.symbol)
                    .font(.title2)
                    .foregroundStyle(page.tint)
            }
            Text(page?.title ?? "Reminders")
                .font(.title.bold())
                .lineLimit(1)
                .accessibilityAddTraits(.isHeader)
            Spacer()
            RemindersMenu(model: model)
        }
        .padding(.horizontal, Self.padding)
    }
}

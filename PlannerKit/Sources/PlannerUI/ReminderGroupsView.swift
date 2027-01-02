import PlannerCore
import SwiftUI

private func title(of heading: ReminderGroup.Heading) -> String {
    switch heading {
    case .category(let name):
        name

    case .completed:
        "Completed"

    case .day(let day):
        Calendar.current.isDateInTomorrow(day) ? "Tomorrow" : day.formatted(.dateTime.weekday(.wide).day().month())

    case .noDate:
        "No Date"

    case .open:
        "To Do"

    case .overdue:
        "Overdue"

    case .today:
        "Today"

    case .uncategorised:
        "Uncategorised"

    case .upcoming:
        "Upcoming"
    }
}

/// The reminders of one page of the Reminders view, under their headings. Goes inside a stack.
/// A click on a tag of a row shows only the reminders with that tag, until the pill on top is clicked, the tag is
/// clicked again or another page is shown; the filter is not kept.
internal struct ReminderGroupsView: View {
    private static let rowSpacing = 2.0
    private static let headingSpacing = 14.0
    /// What the scroll views around add above and below together.
    private static let scrollPadding = 32.0
    private static let filterSpacing = 4.0
    private static let filterPadding = 6.0

    internal let model: DayModel
    internal let sections: [ReminderSection]
    internal let scope: ReminderScope
    /// Written by `RemindersMenu`.
    @AppStorage(ReminderSort.defaultsKey)
    private var sort = ReminderSort.due
    /// Written by `RemindersMenu`.
    @AppStorage(ReminderTags.groupedListsKey)
    private var groupedLists = ""

    /// The tag this page is filtered by, kept in `RemindersPane`, which drops it when the page changes.
    private var tagFilter: String? {
        model.remindersPane.tagFilter.flatMap { $0.scope == scope ? $0.tag : nil }
    }

    private var shownGroups: [ReminderGroup] {
        if case .list(let listID) = scope, groupedLists.split(separator: "\n").contains(where: { $0 == listID }) {
            return reminderGroups(categoryGroups(sections, listID: listID, sort: sort), tagged: tagFilter)
        }
        let groups = reminderGroups(sections, scope: scope, sort: sort, today: .now, calendar: .current)
        return reminderGroups(groups, tagged: tagFilter)
    }

    /// The tag the page is filtered by, as a pill that clears the filter.
    @ViewBuilder private var filterPill: some View {
        if let tagFilter {
            Button {
                model.remindersPane.tagFilter = nil
            } label: {
                HStack(spacing: Self.filterSpacing) {
                    Text("#\(tagFilter)")
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(.secondary)
                }
                .font(.callout)
                .padding(.horizontal, Self.filterPadding)
                .background(.quaternary, in: .capsule)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Filtered by the tag \(tagFilter)")
            .accessibilityHint("Shows every reminder again")
            .help("Show every reminder again")
            // In the column of the checkboxes, and as far under what is above as a heading; what follows brings
            // its own space, a heading above it and a row around it.
            .padding(.leading, ReminderRowView.horizontalPadding)
            .padding(.top, Self.headingSpacing)
        }
    }

    internal var body: some View {
        let groups = shownGroups
        let filter = Binding { tagFilter } set: { tag in
            model.remindersPane.tagFilter = tag.map { (scope, $0) }
        }
        filterPill
        // With no reminders at all, the view around says so once; a filter that nothing matches any more keeps
        // its pill to clear it.
        if groups.isEmpty, !sections.isEmpty, tagFilter == nil {
            WombatEmptyState(.allDone)
                .frame(maxWidth: .infinity)
                // As tall as the scroll view less its padding, so the wombat sits in the middle of the panel.
                .containerRelativeFrame(.vertical) { height, _ in height - Self.scrollPadding }
        }
        ForEach(groups) { group in
            // One group needs no heading, except a day of Upcoming and a category.
            let isCategory = if case .category = group.heading { true } else { false }
            if groups.count > 1 || scope == .upcoming || isCategory {
                VStack(alignment: .leading, spacing: Self.rowSpacing) {
                    Text(title(of: group.heading))
                        .fontWeight(.semibold)
                        .foregroundStyle(group.heading == .overdue ? Color.red : Color.secondary)
                        .accessibilityAddTraits(.isHeader)
                    Divider()
                }
                .padding(.top, Self.headingSpacing)
            }
            ForEach(group.rows) { row in
                ReminderRowView(row: row, model: model, tagFilter: filter)
            }
        }
    }
}

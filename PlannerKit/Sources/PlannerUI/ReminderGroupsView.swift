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
internal struct ReminderGroupsView: View {
    private static let rowSpacing = 2.0
    private static let headingSpacing = 14.0
    /// What the scroll views around add above and below together.
    private static let scrollPadding = 32.0

    internal let model: DayModel
    internal let sections: [ReminderSection]
    internal let scope: ReminderScope
    /// Written by `RemindersMenu`.
    @AppStorage(ReminderSort.defaultsKey)
    private var sort = ReminderSort.due
    /// Written by `RemindersMenu`.
    @AppStorage(ReminderTags.groupedListsKey)
    private var groupedLists = ""

    private var shownGroups: [ReminderGroup] {
        if case .list(let listID) = scope, groupedLists.split(separator: "\n").contains(where: { $0 == listID }) {
            return categoryGroups(sections, listID: listID, sort: sort)
        }
        return reminderGroups(sections, scope: scope, sort: sort, today: .now, calendar: .current)
    }

    internal var body: some View {
        let groups = shownGroups
        // With no reminders at all, the view around says so once.
        if groups.isEmpty, !sections.isEmpty {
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
                ReminderRowView(row: row, model: model)
            }
        }
    }
}

import AppIntents
import PlannerCore
import SwiftUI

/// One entry in the app's entry style: a card filled with the calendar's colour; a reminder differs by its circle,
/// which ticks it; an event opens its details in the app.
internal struct WidgetRow: View {
    private static let spacing = 6.0
    private static let horizontalPadding = 8.0
    private static let verticalPadding = 3.0
    private static let cornerRadius = 8.0
    private static let fillOpacity = 0.2
    private static let titleMix = 0.55

    internal let entry: PlannerCore.TimelineEntry
    internal let tint: Color

    private var time: String {
        guard let interval = entry.interval else {
            return "All-day"
        }
        // A reminder has a time, not a range.
        return entry.kind == .reminder
            ? interval.start.formatted(date: .omitted, time: .shortened)
            : (interval.start..<interval.end).formatted(date: .omitted, time: .shortened)
    }

    private var card: some View {
        HStack(spacing: Self.spacing) {
            if entry.kind == .reminder {
                Toggle(isOn: entry.isCompleted, intent: CompleteReminder(entryID: entry.id)) {
                    Text("Completed")
                }
                .toggleStyle(ReminderCircle())
                .foregroundStyle(tint)
                // Ticked a moment ago and about to leave: there is nothing to tick.
                .disabled(entry.isCompleted)
            }
            VStack(alignment: .leading, spacing: 0) {
                Text(entry.title)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(tint.mix(with: .primary, by: Self.titleMix))
                Text(time)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
            .lineLimit(1)
            Spacer(minLength: 0)
        }
        .padding(.horizontal, Self.horizontalPadding)
        .padding(.vertical, Self.verticalPadding)
        .background(tint.opacity(Self.fillOpacity), in: RoundedRectangle(cornerRadius: Self.cornerRadius))
        .accessibilityElement(children: .combine)
    }

    internal var body: some View {
        // An event its account has given no identifier yet has no link; the small widget has one tap target.
        if entry.kind == .event, let link = entry.stableID.flatMap({ EntryLink.event($0).url }) {
            Link(destination: link) {
                card
            }
        } else {
            card
        }
    }
}

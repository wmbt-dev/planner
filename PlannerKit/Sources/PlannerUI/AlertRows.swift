import PlannerCore
import SwiftUI

/// One "Alert" row for each alert of an entry, the last with a "+" that adds another; "None" when there is none.
internal struct AlertRows: View {
    @Binding internal var alerts: [EntryAlert]
    /// Whether "10 minutes before" and the like are offered; a reminder is alerted on a date only.
    internal let offersOffsets: Bool
    /// When the entry starts or is due: where a new alert on a date begins.
    internal let start: Date

    internal var body: some View {
        ForEach(Array(alerts.enumerated()), id: \.offset) { index, alert in
            LabeledContent("Alert") {
                HStack {
                    if case .onDate(let date) = alert {
                        // The date takes the row; a menu beside it would leave neither enough room.
                        DatePicker("Alert", selection: Binding { date } set: { set(.onDate($0), at: index) })
                            .labelsHidden()
                        Spacer()
                        Button("Remove Alert", systemImage: "minus.circle") { alerts.remove(at: index) }
                            // The form stretches buttons to the row; these two are icons.
                            .buttonSizing(.fitted)
                    } else {
                        menu(Self.title(of: alert), at: index)
                    }
                    // Another alert is added from the last one.
                    if index == alerts.count - 1 {
                        adder
                    }
                }
                .labelStyle(.iconOnly)
                .buttonStyle(.borderless)
            }
        }
        if alerts.isEmpty {
            LabeledContent("Alert") { menu("None", at: 0) }
        }
    }

    @ViewBuilder private var adder: some View {
        if offersOffsets {
            Menu("Add Alert", systemImage: "plus.circle") { choices(at: alerts.count) }
                .menuIndicator(.hidden)
                .buttonSizing(.fitted)
        } else {
            Button("Add Alert", systemImage: "plus.circle") { alerts.append(.onDate(start)) }
                .buttonSizing(.fitted)
        }
    }

    private static func title(of alert: EntryAlert) -> String {
        switch alert {
        case .before(let seconds):
            title(before: seconds)

        case .onDate:
            "On Date"
        }
    }

    internal static func title(before seconds: TimeInterval) -> String {
        guard seconds != 0 else {
            return "At time of event"
        }
        let length = Duration.seconds(abs(seconds))
            .formatted(.units(allowed: [.days, .hours, .minutes], width: .wide))
        return seconds > 0 ? "\(length) before" : "\(length) after"
    }

    /// The choices for the alert at `index`; the index past the last one is the row that adds an alert.
    private func menu(_ title: String, at index: Int) -> some View {
        Menu(title) {
            if alerts.indices.contains(index) {
                Button("None") { alerts.remove(at: index) }
                Divider()
            }
            choices(at: index)
        }
        .buttonStyle(.automatic)
        .labelStyle(.titleOnly)
    }

    /// What an alert can be; picking one sets the alert at `index`, or adds one past the last.
    @ViewBuilder
    private func choices(at index: Int) -> some View {
        if offersOffsets {
            ForEach(EntryAlert.offsets, id: \.self) { seconds in
                Button(Self.title(before: seconds)) { set(.before(seconds), at: index) }
            }
        }
        Button("On Date…") { set(.onDate(start), at: index) }
    }

    private func set(_ alert: EntryAlert, at index: Int) {
        if alerts.indices.contains(index) {
            alerts[index] = alert
        } else {
            alerts.append(alert)
        }
    }
}

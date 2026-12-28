import PlannerCore
import SwiftUI

/// The rows for how often an entry repeats and, when it does, the day it stops.
internal struct RepeatRows: View {
    @Binding internal var repeats: EntryRepeat
    @Binding internal var end: Date?
    /// The first occurrence; the repeat cannot end before it.
    internal let start: Date

    private var hasEnd: Binding<Bool> {
        Binding {
            end != nil
        } set: { isOn in
            end = isOn ? Calendar.current.date(byAdding: .month, value: 1, to: start) ?? start : nil
        }
    }

    internal var body: some View {
        Picker("Repeat", selection: $repeats) {
            // A rule the editor cannot make is offered only to an entry that has one.
            ForEach(EntryRepeat.choices + (repeats == .custom ? [.custom] : []), id: \.self) { choice in
                Text(choice.title)
                    .tag(choice)
            }
        }
        if repeats.rule != nil {
            Toggle("End Repeat", isOn: hasEnd)
            if let end {
                DatePicker(
                    "On",
                    selection: Binding { end } set: { self.end = $0 },
                    in: start...,
                    displayedComponents: .date
                )
            }
        }
    }
}

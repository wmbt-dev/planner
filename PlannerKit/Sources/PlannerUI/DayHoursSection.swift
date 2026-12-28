import PlannerCore
import SwiftUI

/// The settings section for the hours the user's day runs from and to: where the hour grid opens.
internal struct DayHoursSection: View {
    @AppStorage(DayHours.startKey)
    private var start = DayHours.defaultStart
    @AppStorage(DayHours.endKey)
    private var end = DayHours.defaultEnd

    internal var body: some View {
        Section {
            Picker("Day Starts At", selection: $start) {
                ForEach(0..<end, id: \.self) { hour in
                    Text(Self.name(of: hour)).tag(hour)
                }
            }
            Picker("Day Ends At", selection: $end) {
                ForEach((start + 1)...DayHours.dayLength, id: \.self) { hour in
                    Text(Self.name(of: hour)).tag(hour)
                }
            }
        } header: {
            Text("Day")
        } footer: {
            Text("""
                A day opens at its start, or at its first entry when that is earlier. Today opens with the \
                current time in the middle, and shows nothing before the start or after the end of the day \
                while it lasts.
                """)
        }
    }

    /// An hour of the day as the user's clock writes it.
    private static func name(of hour: Int) -> String {
        let midnight = Calendar.current.startOfDay(for: .now)
        let moment = Calendar.current.date(byAdding: .hour, value: hour, to: midnight) ?? midnight
        return moment.formatted(date: .omitted, time: .shortened)
    }
}

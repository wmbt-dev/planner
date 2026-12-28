import PlannerCore
import SwiftUI

/// The rows of an event below its title, each edited in place. Shared by creating and editing.
internal struct EventFields: View {
    @Binding internal var draft: EventDraft
    internal let model: DayModel
    /// Whether the host lists the mentioned reminders itself, see `NotesField`.
    internal var hidesMentions = false

    @AppStorage(ExtraTimeZone.defaultsKey)
    private var storedZones = Data()

    private var dateComponents: DatePickerComponents {
        draft.isAllDay ? .date : [.date, .hourAndMinute]
    }

    /// The zone the date pickers show the times in: the event's own. An all-day or floating event has none.
    private var zone: TimeZone {
        draft.isAllDay ? .current : draft.timeZoneID.flatMap(TimeZone.init(identifier:)) ?? .current
    }

    /// What "show as" can be in the picked calendar; iCloud calendars, for one, do not keep it.
    private var availabilities: [EventDraft.Availability] {
        model.calendars.first { $0.id == draft.calendarID }?.availabilities ?? []
    }

    private var availability: Binding<EventDraft.Availability> {
        Binding { draft.availability ?? .busy } set: { draft.availability = $0 }
    }

    /// The start in each extra time zone of the settings; empty without any.
    private var startsElsewhere: String {
        ExtraTimeZone.shown(data: storedZones)
            .map { "\($0.title) \($0.time(at: draft.start, minutes: true))" }
            .joined(separator: " · ")
    }

    internal var body: some View {
        TextField("Location", text: $draft.location, prompt: Text("Add Location"))
        Toggle("All-day", isOn: $draft.isAllDay)
        Group {
            DatePicker("Starts", selection: $draft.start, displayedComponents: dateComponents)
            DatePicker("Ends", selection: $draft.end, in: draft.start..., displayedComponents: dateComponents)
        }
        .environment(\.timeZone, zone)
        if !draft.isAllDay {
            TimeZonePicker(zoneID: $draft.timeZoneID)
            if !startsElsewhere.isEmpty {
                LabeledContent("Starts Elsewhere", value: startsElsewhere)
            }
        }
        CalendarPicker(
            title: "Calendar",
            calendars: model.calendars,
            isForReminders: false,
            selection: $draft.calendarID
        )
        RepeatRows(repeats: $draft.repeats, end: $draft.repeatEnd, start: draft.start)
        AlertRows(alerts: $draft.alerts, offersOffsets: true, start: draft.start)
        if !availabilities.isEmpty {
            Picker("Show As", selection: availability) {
                ForEach(availabilities, id: \.self) { choice in
                    Text(choice.title)
                        .tag(choice)
                }
            }
        }
        // URL and notes without a box, as the title; the notes grow with their text.
        TextField("URL", text: $draft.link, prompt: Text("Add URL"))
            .textFieldStyle(.plain)
            .autocorrectionDisabled()
        NotesField(text: $draft.notes, hidesMentions: hidesMentions)
    }
}

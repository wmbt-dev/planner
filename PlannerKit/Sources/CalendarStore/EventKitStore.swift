import CoreGraphics
import EventKit
import Foundation
import PlannerCore

/// How long before the first day shown a completed reminder of that day may have been ticked: 30 days.
private let completedMargin = 2_592_000.0

/// The only owner of `EKEventStore`. Callers get Sendable values; no EventKit object leaves the actor.
public actor EventKitStore {
    /// Posted when the calendar database changes, or the user changes what the app may access.
    public static let changedNotification = Notification.Name.EKEventStoreChanged

    internal let store = EKEventStore()

    /// What the app has no full access to: "calendars", "reminders", both or nothing.
    public var missingAccess: [String] {
        [(EKEntityType.event, "calendars"), (.reminder, "reminders")]
            .filter { EKEventStore.authorizationStatus(for: $0.0) != .fullAccess }
            .map(\.1)
    }

    /// Calendars and reminder lists of every account, by name.
    public var calendars: [CalendarInfo] {
        [EKEntityType.event, .reminder].flatMap { type in
            store.calendars(for: type)
                .map { calendar in
                    CalendarInfo(
                        id: calendar.calendarIdentifier,
                        name: calendar.title,
                        colorHex: Self.hex(calendar.cgColor),
                        isReminderList: type == .reminder,
                        accountName: calendar.source?.title ?? "",
                        allowsModifications: calendar.allowsContentModifications,
                        availabilities: Self.availabilities(in: calendar.supportedEventAvailabilities)
                    )
                }
                .sorted { ($0.name, $0.id) < ($1.name, $1.id) }
        }
    }

    /// Creates the store. Access is requested separately with `requestAccess()`.
    public init() {
        // Nothing to set up: the event store is created with the actor.
    }

    /// 0xRRGGBB in sRGB; grey when the calendar has no usable colour.
    private static func hex(_ color: CGColor?) -> UInt32 {
        let grey: UInt32 = 0x8E8E93
        let channelMax = 255.0
        let channelBits: UInt32 = 8
        guard let space = CGColorSpace(name: CGColorSpace.sRGB),
              let converted = color?.converted(to: space, intent: .defaultIntent, options: nil),
              let components = converted.components, components.count > space.numberOfComponents else {
            return grey
        }
        return components.prefix(space.numberOfComponents).reduce(0) { hex, channel in
            hex << channelBits | UInt32((min(max(channel, 0), 1) * channelMax).rounded())
        }
    }

    /// Without `findsCallLinks` the snapshot has no call link: finding one is most of the time a read takes.
    internal static func snapshot(of event: EKEvent, findsCallLinks: Bool) -> EventSnapshot {
        // The user's own answer; an event without invitees has none.
        let attendee = event.hasAttendees ? event.attendees?.first(where: \.isCurrentUser) : nil
        let answer = attendee?.participantStatus
        let isAnswered = answer == .declined || answer == .tentative
        return EventSnapshot(
            // eventIdentifier is shared by every occurrence of a recurring event, so the start makes it unique.
            id: "\(event.eventIdentifier ?? UUID().uuidString)@\(event.startDate.timeIntervalSince1970)",
            title: event.title ?? "",
            start: event.startDate,
            end: event.endDate,
            isAllDay: event.isAllDay,
            calendarID: event.calendar?.calendarIdentifier ?? "",
            location: event.location,
            callLink: findsCallLinks ? CallLink(
                in: [event.url?.absoluteString, event.location, event.notes],
                // Who joins: the user's address on the event, else the account when it is named by its address.
                accounts: [attendee?.url.absoluteString.removingPercentEncoding, event.calendar?.source?.title]
            ) : nil,
            externalID: event.calendarItemExternalIdentifier,
            occurrence: event.occurrenceDate,
            notes: event.notes,
            blocksTime: ![.free, .tentative].contains(event.availability) && event.status != .canceled && !isAnswered,
            needsAnswer: answer == .pending && event.status != .canceled,
            isOfSeries: event.hasRecurrenceRules || event.isDetached,
            isRepeating: event.hasRecurrenceRules
        )
    }

    /// Asks the system to fetch what is new from the accounts, as Calendar's Refresh does. It returns at once;
    /// `changedNotification` follows when something arrived.
    public func refreshSources() {
        store.refreshSourcesIfNecessary()
    }

    /// Asks for full access to events, then reminders. The system prompts only the first time.
    public func requestAccess() async {
        // A failed request leaves access missing, which `missingAccess` reports.
        _ = try? await store.requestFullAccessToEvents()
        _ = try? await store.requestFullAccessToReminders()
    }

    /// Events and reminders of each of `days`, which must be in order, keyed by the date passed in.
    /// Completed reminders only when asked for.
    public func entries(
        on days: [Date],
        calendar: Calendar = .current,
        includesCompleted: Bool = false,
        findsCallLinks: Bool = true
    ) async -> [Date: [TimelineEntry]] {
        let intervals = days.compactMap { calendar.dateInterval(of: .day, for: $0) }
        guard let start = intervals.first?.start, let end = intervals.last?.end else {
            return [:]
        }
        let reminders = await reminders(from: start, to: end, includesCompleted: includesCompleted)
        let events = events(from: start, to: end, findsCallLinks: findsCallLinks)
        let now = Date.now
        return Dictionary(uniqueKeysWithValues: zip(days, intervals).map { day, interval in
            (day, dayEntries(events: events, reminders: reminders, on: interval, today: now, calendar: calendar))
        })
    }

    internal func events(from start: Date, to end: Date, findsCallLinks: Bool) -> [EventSnapshot] {
        store.events(matching: store.predicateForEvents(withStart: start, end: end, calendars: nil))
            .map { Self.snapshot(of: $0, findsCallLinks: findsCallLinks) }
    }

    /// Open reminders due before `end`, the overdue ones included, and on request the completed ones due
    /// from `start`.
    internal func reminders(from start: Date, to end: Date, includesCompleted: Bool) async -> [ReminderSnapshot] {
        let open = await reminders(
            matching: store.predicateForIncompleteReminders(withDueDateStarting: nil, ending: end, calendars: nil),
            from: start,
            to: end
        )
        guard includesCompleted else {
            return open
        }
        // EventKit finds completed reminders by the day they were ticked, not by the due day, and reading every
        // completed reminder there ever was takes seconds.
        // shortcut: misses a reminder ticked more than 30 days before the first day shown, widen the margin if
        // that comes up.
        let ticked = store.predicateForCompletedReminders(
            withCompletionDateStarting: start.addingTimeInterval(-completedMargin),
            ending: nil,
            calendars: nil
        )
        return open + (await reminders(matching: ticked, from: start, to: end))
    }

    /// The reminders `predicate` finds that are due before `end`, the completed ones only if due from `start`.
    private func reminders(
        matching predicate: NSPredicate,
        from start: Date,
        to end: Date
    ) async -> [ReminderSnapshot] {
        let gregorian = Calendar(identifier: .gregorian)
        return await withCheckedContinuation { continuation in
            // @Sendable, because EventKit calls back on its own queue, not on the actor.
            store.fetchReminders(matching: predicate) { @Sendable reminders in
                continuation.resume(returning: (reminders ?? []).compactMap { reminder in
                    guard let due = reminder.dueDateComponents, let date = gregorian.date(from: due), date < end,
                          !reminder.isCompleted || date >= start else {
                        return nil
                    }
                    return ReminderSnapshot(
                        id: reminder.calendarItemIdentifier,
                        title: reminder.title ?? "",
                        due: due,
                        calendarID: reminder.calendar?.calendarIdentifier ?? "",
                        isCompleted: reminder.isCompleted
                    )
                })
            }
        }
    }
}

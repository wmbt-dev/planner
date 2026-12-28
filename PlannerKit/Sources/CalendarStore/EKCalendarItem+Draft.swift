import EventKit
import Foundation
import PlannerCore

extension EKCalendarItem {
    /// How the item repeats, and a moment on the last day it does. A rule the editor cannot show is `custom`.
    internal var entryRepeat: (repeats: EntryRepeat, end: Date?) {
        guard let rule = recurrenceRules?.first else {
            return (.never, nil)
        }
        let extras = [
            rule.daysOfTheWeek?.count, rule.daysOfTheMonth?.count, rule.daysOfTheYear?.count,
            rule.weeksOfTheYear?.count, rule.monthsOfTheYear?.count, rule.setPositions?.count,
            rule.recurrenceEnd?.occurrenceCount, (recurrenceRules?.count ?? 1) - 1,
        ]
        let frequency = frequency(rule.frequency)
        let repeats = EntryRepeat(
            frequency: frequency ?? .daily,
            interval: rule.interval,
            isPlain: frequency != nil && extras.allSatisfy { ($0 ?? 0) == 0 }
        )
        return (repeats, rule.recurrenceEnd?.endDate)
    }

    /// The alerts the editor shows. Alerts on arriving at or leaving a place are not among them, and are kept.
    internal var entryAlerts: [EntryAlert] {
        (alarms ?? []).filter { $0.structuredLocation == nil }
            .map { EntryAlert(absoluteDate: $0.absoluteDate, relativeOffset: $0.relativeOffset) }
    }

    /// Replaces the rule with a plain one that ends on the day of `end`. A `custom` rule stays as it is.
    internal func setRepeat(_ repeats: EntryRepeat, end: Date?) {
        guard repeats != .custom else {
            return
        }
        // Through the whole last day, whatever time of it the date picker left in `end`.
        let lastMoment = end.flatMap { Calendar.current.dateInterval(of: .day, for: $0)?.end.addingTimeInterval(-1) }
        recurrenceRules = repeats.rule.map { rule in
            [
                EKRecurrenceRule(
                    recurrenceWith: eventKitFrequency(rule.frequency),
                    interval: rule.interval,
                    end: lastMoment.map(EKRecurrenceEnd.init(end:))
                ),
            ]
        }
    }

    /// Replaces the alerts the editor shows with `alerts`.
    internal func setAlerts(_ alerts: [EntryAlert]) {
        for alarm in alarms ?? [] where alarm.structuredLocation == nil {
            removeAlarm(alarm)
        }
        for alert in alerts {
            switch alert {
            case .before(let seconds):
                addAlarm(EKAlarm(relativeOffset: 0 - seconds))

            case .onDate(let date):
                addAlarm(EKAlarm(absoluteDate: date))
            }
        }
    }
}

private func frequency(_ frequency: EKRecurrenceFrequency) -> EntryRepeat.Frequency? {
    switch frequency {
    case .daily:
        .daily

    case .weekly:
        .weekly

    case .monthly:
        .monthly

    case .yearly:
        .yearly

    @unknown default:
        nil
    }
}

private func eventKitFrequency(_ frequency: EntryRepeat.Frequency) -> EKRecurrenceFrequency {
    switch frequency {
    case .daily:
        .daily

    case .weekly:
        .weekly

    case .monthly:
        .monthly

    case .yearly:
        .yearly
    }
}

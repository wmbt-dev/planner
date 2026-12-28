import Foundation
import PlannerCore

/// The calendars as the mirror executor sees them: the system's, or an in-memory fake in the tests.
internal protocol MirrorCalendars {
    /// Every calendar there is now.
    var calendars: [CalendarInfo] { get }

    /// The events of the calendars with `calendarIDs` that touch `window`, each occurrence of a series by itself.
    mutating func events(in window: DateInterval, calendarIDs: [String]) -> [EventSnapshot]

    /// Writes all of `pass` or, when it throws, nothing. New copies go into the calendar with `calendarID`.
    mutating func write(_ pass: MirrorPass, to calendarID: String) throws
}

/// One pass of `rule` over `store`: plans it and, with `writes`, applies the plan. Returns what was planned.
///
/// A dry run works for a rule that is off. Throws a `MirrorRefusal`, before anything is written, when the rule must
/// not run or the plan is not safe to apply, and the store's own error when writing fails.
internal func runMirror(
    _ rule: MirrorRule,
    in store: inout some MirrorCalendars,
    writes: Bool,
    today: Date,
    calendar: Calendar
) throws -> MirrorPlan {
    let window = MirrorPass.window(of: rule, around: today, calendar: calendar)
    let pass = try MirrorPass(
        rule: rule,
        sources: store.events(in: window, calendarIDs: rule.sourceCalendarIDs),
        targets: store.events(in: window, calendarIDs: [rule.targetCalendarID]),
        calendars: store.calendars,
        today: today,
        calendar: calendar
    )
    guard writes else {
        return pass.plan
    }
    guard rule.isEnabled else {
        throw MirrorRefusal.disabled
    }
    guard pass.deletes.count <= MirrorPass.deleteCap else {
        throw MirrorRefusal.tooManyDeletes(pass.deletes.count)
    }
    // The planner only ever picks copies of this rule; this is checked again here, where a mistake would cost data.
    let touched = pass.updates.map(\.target) + pass.deletes
    guard touched.allSatisfy({ $0.calendarID == rule.targetCalendarID && $0.mirror?.ruleID == rule.id }) else {
        throw MirrorRefusal.unmarkedEvent
    }
    if !pass.plan.isEmpty {
        try store.write(pass, to: rule.targetCalendarID)
    }
    return pass.plan
}

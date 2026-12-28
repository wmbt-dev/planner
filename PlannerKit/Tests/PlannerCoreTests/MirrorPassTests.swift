import Foundation
import PlannerCore
import Testing

private let hour = 3_600.0
private let dayHours = 24.0
/// Thursday 24 December 2026, 00:00 UTC.
private let midnightSeconds = 1_798_070_400.0
private let midnight = Date(timeIntervalSince1970: midnightSeconds)
private let afternoon = 15.0
private let today = midnight + afternoon * hour

private let allCalendars = [
    CalendarInfo(id: "personal", name: "Personal", colorHex: 0),
    CalendarInfo(id: "family", name: "Family", colorHex: 0),
    CalendarInfo(id: "work", name: "Work", colorHex: 0),
    CalendarInfo(id: "holidays", name: "Holidays", colorHex: 0, allowsModifications: false),
    CalendarInfo(id: "tasks", name: "Tasks", colorHex: 0, isReminderList: true),
]

private func utc() -> Calendar {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = .gmt
    return calendar
}

private func makeRule(
    id: String = "rule",
    sources: [String] = ["personal", "family"],
    target: String = "work",
    fields: [MirrorRule.Field] = [],
    placeholder: String = "Busy",
    includesAllDay: Bool = false,
    includesFree: Bool = false
) -> MirrorRule {
    MirrorRule(
        id: id,
        sourceCalendarIDs: sources,
        targetCalendarID: target,
        fields: Set(fields),
        placeholderTitle: placeholder,
        includesAllDay: includesAllDay,
        includesFree: includesFree
    )
}

/// An event `start` hours after midnight of today; `key` is its external identifier.
private func event(
    _ key: String?,
    _ title: String = "Dentist",
    in calendarID: String = "personal",
    at start: Double = 9,
    hours: Double = 1,
    isAllDay: Bool = false,
    occurrence: Double? = nil,
    notes: String? = "Bring x-rays",
    blocksTime: Bool = true
) -> EventSnapshot {
    EventSnapshot(
        id: "\(key ?? "local")@\(calendarID)@\(start)",
        title: title,
        start: midnight + start * hour,
        end: midnight + (start + hours) * hour,
        isAllDay: isAllDay,
        calendarID: calendarID,
        location: "Room 4",
        externalID: key,
        occurrence: midnight + (occurrence ?? start) * hour,
        notes: notes,
        blocksTime: blocksTime
    )
}

private func pass(
    _ rule: MirrorRule,
    sources: [EventSnapshot],
    targets: [EventSnapshot] = [],
    calendars: [CalendarInfo] = allCalendars
) throws(MirrorRefusal) -> MirrorPass {
    try MirrorPass(rule: rule, sources: sources, targets: targets, calendars: calendars, today: today, calendar: utc())
}

/// The target calendar after `pass` was written over `targets`.
private func written(_ pass: MirrorPass, over targets: [EventSnapshot] = []) -> [EventSnapshot] {
    let replaced = Set((pass.deletes + pass.updates.map(\.target)).map(\.id))
    return targets.filter { !replaced.contains($0.id) } + (pass.creates + pass.updates.map(\.copy)).map { copy in
        EventSnapshot(
            id: "copy of \(copy.marker.line)",
            title: copy.title,
            start: copy.start,
            end: copy.end,
            isAllDay: copy.isAllDay,
            calendarID: "work",
            location: copy.location,
            notes: copy.notes
        )
    }
}

@Test
internal func everyOccurrenceInTheWindowGetsItsOwnCopy() throws {
    let planned = try pass(makeRule(), sources: [
        event("series", at: 9),
        event("series", at: 9 + dayHours),
        event("single", in: "family", at: 12),
    ])

    let starts: [Double] = [9, 12, 9 + dayHours]

    #expect(planned.creates.map(\.start) == starts.map { midnight + $0 * hour })
    #expect(Set(planned.creates.map(\.marker)).count == planned.creates.count)
    #expect(planned.updates.isEmpty)
    #expect(planned.deletes.isEmpty)
    #expect(planned.plan.creates.map(\.title) == ["Busy", "Busy", "Busy"])
}

@Test(arguments: [
    // Days and hours from midnight of today; the window is 7 days back and 60 ahead, whole days.
    (-7.0, 0.0, 1),
    (-7.0, -2.0, 0),
    (60.0, 23.0, 1),
    (61.0, 0.0, 0),
])
internal func onlyEventsInTheWindowAreMirrored(days: Double, hours: Double, copies: Int) throws {
    let source = event("a", at: days * dayHours + hours)

    #expect(try pass(makeRule(), sources: [source]).creates.count == copies)
}

@Test(arguments: [
    // An all-day event, one that blocks time, the rule's two switches: mirrored or not.
    (false, true, false, false, true),
    (true, true, false, false, false),
    (true, true, true, false, true),
    (false, false, false, false, false),
    (false, false, false, true, true),
    (true, false, true, false, false),
    (true, false, false, true, false),
    (true, false, true, true, true),
])
internal func allDayAndFreeEventsAreSkippedUnlessTheRuleIncludesThem(
    isAllDay: Bool,
    blocksTime: Bool,
    includesAllDay: Bool,
    includesFree: Bool,
    isMirrored: Bool
) throws {
    let source = event("a", at: 0, hours: isAllDay ? dayHours : 1, isAllDay: isAllDay, blocksTime: blocksTime)
    let planned = try pass(makeRule(includesAllDay: includesAllDay, includesFree: includesFree), sources: [source])

    #expect(planned.creates.count == (isMirrored ? 1 : 0))
}

@Test
internal func mirrorsAndEventsWithoutAnIdentifierAreNeverSources() throws {
    let other = MirrorMarker(ruleID: "other", sourceID: "x", occurrence: 0)
    let own = MirrorMarker(ruleID: "rule", sourceID: "y", occurrence: 0)
    let planned = try pass(makeRule(includesAllDay: true, includesFree: true), sources: [
        event("a", notes: other.line),
        event("b", in: "family", notes: "Bring x-rays\n\(own.line)"),
        event(nil, at: 11),
    ])

    #expect(planned.plan.isEmpty)
}

@Test(arguments: [
    ([MirrorRule.Field](), "Busy", "", false),
    ([.title], "Dentist", "", false),
    ([.location], "Busy", "Room 4", false),
    ([.notes], "Busy", "", true),
    ([.title, .location, .notes], "Dentist", "Room 4", true),
])
internal func copyCarriesOnlyTheFieldsOfTheRule(
    fields: [MirrorRule.Field],
    title: String,
    location: String,
    hasNotes: Bool
) throws {
    let source = event("a")
    let copy = try #require(try pass(makeRule(fields: fields), sources: [source]).creates.first)

    #expect(copy.title == title)
    #expect(copy.location ?? "" == location)
    #expect(copy.notes == (hasNotes ? "Bring x-rays\n\n" : "") + copy.marker.line)
    #expect(copy.marker.line == "wmbt-mirror:rule|\(Int(source.start.timeIntervalSince1970))|a")
    #expect(copy.start == source.start)
    #expect(copy.end == source.end)
    #expect(!copy.isAllDay)
}

@Test(arguments: [
    ([MirrorRule.Field](), "Blocked", "Dentist", "Blocked"),
    ([], "  ", "Dentist", "Busy"),
    ([.title], "Blocked", "", "Blocked"),
    ([.title], "Blocked", " Dentist ", "Dentist"),
])
internal func copyWithoutATitleGetsThePlaceholder(
    fields: [MirrorRule.Field],
    placeholder: String,
    sourceTitle: String,
    title: String
) throws {
    let planned = try pass(makeRule(fields: fields, placeholder: placeholder), sources: [event("a", sourceTitle)])

    #expect(planned.creates.map(\.title) == [title])
}

@Test(arguments: [[MirrorRule.Field](), [.title], [.title, .location, .notes]])
internal func secondPassRightAfterAPassDoesNothing(fields: [MirrorRule.Field]) throws {
    let rule = makeRule(fields: fields, includesAllDay: true, includesFree: true)
    let sources = [
        event("series", at: 9),
        event("series", at: 9 + dayHours),
        event("day", "Christmas Eve", in: "family", at: 0, hours: dayHours - 1 / hour, isAllDay: true, notes: nil),
        event("free", at: 14, blocksTime: false),
    ]
    let ordinary = event("meeting", "Standup", in: "work", at: 10)
    let first = try pass(rule, sources: sources, targets: [ordinary])
    let targets = written(first, over: [ordinary])

    #expect(first.creates.count == sources.count)
    #expect(try pass(rule, sources: sources, targets: targets).plan.isEmpty)
}

@Test
internal func copyThatAnAccountHandsBackSlightlyChangedIsLeftAlone() throws {
    let rule = makeRule(fields: [.title, .location, .notes], includesAllDay: true)
    let sources = [event("a"), event("day", at: 0, hours: dayHours - 1 / hour, isAllDay: true)]
    let handedBack = written(try pass(rule, sources: sources)).map { copy in
        EventSnapshot(
            id: copy.id,
            title: copy.title + " ",
            start: copy.start,
            // All-day copies can differ by seconds between accounts.
            end: copy.isAllDay ? copy.end - 1 : copy.end,
            isAllDay: copy.isAllDay,
            calendarID: copy.calendarID,
            location: copy.location,
            notes: (copy.notes ?? "").replacing("\n", with: "\r\n") + "\r\n"
        )
    }

    #expect(try pass(rule, sources: sources, targets: handedBack).plan.isEmpty)
}

@Test(arguments: [
    // The source after the first pass, the fields of the rule: is its copy updated?
    (10.0, 1.0, "Dentist", [MirrorRule.Field](), true),
    (9.0, 2.0, "Dentist", [], true),
    (9.0, 1.0, "Orthodontist", [], false),
    (9.0, 1.0, "Orthodontist", [.title], true),
    (9.0, 1.0, "Dentist", [.title, .location, .notes], false),
])
internal func copyIsUpdatedOnlyWhenWhatItCarriesChanged(
    start: Double,
    hours: Double,
    title: String,
    fields: [MirrorRule.Field],
    isUpdated: Bool
) throws {
    let rule = makeRule(fields: fields)
    let targets = written(try pass(rule, sources: [event("a")]))
    // A moved occurrence of a series keeps the moment it was first planned for.
    let changed = event("a", title, at: start, hours: hours, occurrence: 9)
    let planned = try pass(rule, sources: [changed], targets: targets)

    #expect(planned.creates.isEmpty)
    #expect(planned.deletes.isEmpty)
    #expect(planned.updates.map(\.target) == (isUpdated ? targets : []))
    #expect(planned.updates.map(\.copy.start) == (isUpdated ? [changed.start] : []))
    #expect(planned.plan.updates.map(\.id) == (isUpdated ? targets.map(\.id) : []))
}

@Test
internal func copyWhoseSourceIsGoneOrNoLongerMirroredIsDeleted() throws {
    let sources = [event("gone"), event("declined", at: 11), event("kept", at: 13)]
    let targets = written(try pass(makeRule(), sources: sources))
    let left = [event("declined", at: 11, blocksTime: false), event("kept", at: 13)]
    let planned = try pass(makeRule(), sources: left, targets: targets)

    #expect(planned.creates.isEmpty)
    #expect(planned.updates.isEmpty)
    #expect(planned.deletes == Array(targets.prefix(2)))
    #expect(planned.plan.deletes.map(\.id) == targets.prefix(2).map(\.id))
}

@Test
internal func copyThatAgedOutOfTheWindowIsLeftAlone() throws {
    let old = MirrorMarker(ruleID: "rule", sourceID: "old", occurrence: 0)
    let aged = event(nil, "Busy", in: "work", at: -8 * dayHours, notes: old.line)

    #expect(try pass(makeRule(), sources: [event("kept")], targets: [aged]).deletes.isEmpty)
}

@Test(arguments: [
    // The source events the fetch gave, whether it gave the source calendars: are orphaned copies deleted?
    (true, true, true),
    (false, true, false),
    (true, false, false),
    (false, false, false),
])
internal func nothingIsDeletedWhenTheFetchLooksIncomplete(hasSources: Bool, hasCalendars: Bool, deletes: Bool) throws {
    let targets = written(try pass(makeRule(), sources: [event("gone"), event("kept", in: "family", at: 13)]))
    let planned = try pass(
        makeRule(),
        sources: hasSources ? [event("kept", in: "family", at: 13)] : [],
        targets: targets,
        calendars: allCalendars.filter { hasCalendars || $0.id != "personal" }
    )

    #expect(planned.deletes.count == (deletes ? 1 : 0))
    #expect(planned.creates.isEmpty)
    #expect(planned.updates.isEmpty)
}

@Test
internal func onlyCopiesOfThisRuleInItsTargetAreEverTouched() throws {
    let stale = MirrorMarker(ruleID: "rule", sourceID: "gone", occurrence: 0)
    let foreign = MirrorMarker(ruleID: "other", sourceID: "gone", occurrence: 0)
    let targets = [
        event("meeting", "Standup", in: "work", at: 10),
        event(nil, "Busy", in: "work", at: 11, notes: foreign.line),
        // Not in the target calendar, whatever the caller passed.
        event(nil, "Busy", in: "holidays", at: 12, notes: stale.line),
        event(nil, "Busy", in: "work", at: 13, notes: stale.line),
    ]
    let planned = try pass(makeRule(), sources: [event("kept", at: 15)], targets: targets)

    #expect(planned.creates.count == 1)
    #expect(planned.updates.isEmpty)
    #expect(planned.deletes == [targets[3]])
}

@Test
internal func oneEventInTwoSourceCalendarsGetsOneCopyAndSpareCopiesGo() throws {
    let sources = [event("shared", in: "personal"), event("shared", in: "family")]
    let first = try pass(makeRule(), sources: sources)
    let copy = try #require(written(first).first)
    let spare = EventSnapshot(
        id: "spare",
        title: copy.title,
        start: copy.start,
        end: copy.end,
        calendarID: copy.calendarID,
        notes: copy.notes
    )
    let second = try pass(makeRule(), sources: sources, targets: [copy, spare])

    #expect(first.creates.count == 1)
    #expect(second.creates.isEmpty)
    #expect(second.updates.isEmpty)
    #expect(second.deletes.count == 1)
}

@Test(arguments: [
    (makeRule(target: "personal"), MirrorRefusal.targetIsSource),
    (makeRule(target: "gone"), .targetMissing),
    (makeRule(target: ""), .targetMissing),
    (makeRule(target: "tasks"), .targetMissing),
    (makeRule(target: "holidays"), .targetReadOnly),
    (makeRule(id: "a|b"), .unusableRuleID),
    (makeRule(id: ""), .unusableRuleID),
])
internal func ruleThatMustNotRunIsRefused(rule: MirrorRule, refusal: MirrorRefusal) {
    #expect(throws: refusal) {
        try pass(rule, sources: [event("a")])
    }
    #expect(refusal.errorDescription?.isEmpty == false)
}

@Test
internal func passThatReadsNoCalendarsIsRefused() {
    #expect(throws: MirrorRefusal.targetMissing) {
        try pass(makeRule(), sources: [], calendars: [])
    }
}

import Foundation

/// The operations of one pass of a mirror rule: what the executor writes, and the `MirrorPlan` that sums it up.
public struct MirrorPass: Sendable, Hashable {
    /// A copy in the target calendar, with what it becomes.
    public struct Update: Sendable, Hashable {
        public let target: EventSnapshot
        public let copy: MirrorCopy
    }

    /// The most copies one pass may delete. A pass that wants more writes nothing.
    public static let deleteCap = 25

    /// Copies to add to the target calendar.
    public let creates: [MirrorCopy]
    /// Copies to change, because their source changed.
    public let updates: [Update]
    /// Copies to remove, because their source is gone or another copy of it exists.
    public let deletes: [EventSnapshot]

    /// The pass as the settings show it.
    public var plan: MirrorPlan {
        MirrorPlan(
            creates: creates.map { MirrorPlan.Item(id: $0.marker.line, title: $0.title, start: $0.start, end: $0.end) },
            updates: updates.map { update in
                MirrorPlan.Item(
                    id: update.target.id,
                    title: update.copy.title,
                    start: update.copy.start,
                    end: update.copy.end
                )
            },
            deletes: deletes.map { MirrorPlan.Item(id: $0.id, title: $0.title, start: $0.start, end: $0.end) }
        )
    }

    /// Plans a pass of `rule` from what a fetch of its window gave: `sources`, the events of its source calendars,
    /// `targets`, those of its target calendar, and `calendars`, all the store has. Throws when the rule must not run.
    ///
    /// Only events that carry the marker of this rule are ever changed or deleted. Nothing is deleted when the fetch
    /// looks incomplete: a source calendar is missing, or no source event came back at all.
    public init(
        rule: MirrorRule,
        sources: [EventSnapshot],
        targets: [EventSnapshot],
        calendars: [CalendarInfo],
        today: Date,
        calendar: Calendar = .current
    ) throws(MirrorRefusal) {
        try Self.check(rule, against: calendars)
        let window = Self.window(of: rule, around: today, calendar: calendar)
        let isInWindow: (EventSnapshot) -> Bool = { $0.start < window.end && $0.end >= window.start }
        let sourceIDs = Set(rule.sourceCalendarIDs)
        let fetched = sources.filter { sourceIDs.contains($0.calendarID) }

        var copies: [MirrorMarker: EventSnapshot] = [:]
        var spares: [EventSnapshot] = []
        for target in sortedByStart(targets) where target.calendarID == rule.targetCalendarID {
            guard let marker = target.mirror, marker.ruleID == rule.id else {
                continue
            }
            if copies.updateValue(copies[marker] ?? target, forKey: marker) != nil {
                spares.append(target)
            }
        }

        var wanted: [MirrorMarker: MirrorCopy] = [:]
        for source in sortedByStart(fetched) where isInWindow(source) {
            // The same event in two source calendars has one key, and so one copy.
            if let copy = MirrorCopy(of: source, rule: rule, calendar: calendar), wanted[copy.marker] == nil {
                wanted[copy.marker] = copy
            }
        }
        let inOrder = wanted.values.sorted { ($0.start, $0.marker.line) < ($1.start, $1.marker.line) }
        creates = inOrder.filter { copies[$0.marker] == nil }
        updates = inOrder.compactMap { copy in
            copies[copy.marker].flatMap { target in
                copy.matches(target, calendar: calendar) ? nil : Update(target: target, copy: copy)
            }
        }
        // The store is known to return nothing now and then; a pass that may have read too little deletes nothing.
        let isWholeFetch = sourceIDs.isSubset(of: calendars.map(\.id)) && !fetched.isEmpty
        // A copy that aged out of the window has a source the fetch could not return, so it stays.
        let orphans = copies.filter { wanted[$0.key] == nil && isInWindow($0.value) }.values
        deletes = isWholeFetch ? sortedByStart(spares + orphans) : []
    }

    /// The days `rule` mirrors: from the start of the day `daysBack` before `today` to the end of the day
    /// `daysAhead` after it.
    public static func window(of rule: MirrorRule, around today: Date, calendar: Calendar) -> DateInterval {
        let day = calendar.startOfDay(for: today)
        let start = calendar.date(byAdding: .day, value: -max(rule.daysBack, 0), to: day) ?? day
        let end = calendar.date(byAdding: .day, value: max(rule.daysAhead, 0) + 1, to: day) ?? day
        return DateInterval(start: start, end: max(start, end))
    }

    /// Throws when `rule` must not run at all with `calendars`, those the store has now.
    private static func check(_ rule: MirrorRule, against calendars: [CalendarInfo]) throws(MirrorRefusal) {
        guard MirrorMarker(ruleID: rule.id, sourceID: "source", occurrence: 0).isReadable else {
            throw .unusableRuleID
        }
        // Never write to a source calendar.
        guard !rule.sourceCalendarIDs.contains(rule.targetCalendarID) else {
            throw .targetIsSource
        }
        guard let target = calendars.first(where: { $0.id == rule.targetCalendarID && !$0.isReminderList }) else {
            throw .targetMissing
        }
        guard target.allowsModifications else {
            throw .targetReadOnly
        }
    }
}

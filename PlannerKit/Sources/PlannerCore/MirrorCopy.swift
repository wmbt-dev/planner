import Foundation

/// What a mirror writes into the target calendar for one source occurrence: only the fields its rule names.
public struct MirrorCopy: Sendable, Hashable {
    /// Names the rule and the source; the last line of `notes`.
    public let marker: MirrorMarker
    public let title: String
    public let start: Date
    public let end: Date
    public let isAllDay: Bool
    public let location: String?
    /// The source's notes when the rule copies them, then the marker line.
    public let notes: String

    /// The copy `rule` makes of `source`, or `nil` when the rule skips it: an all-day event or one that does not
    /// block time unless the rule includes them, a mirror, and an event no marker can name.
    public init?(of source: EventSnapshot, rule: MirrorRule, calendar: Calendar) {
        guard source.mirror == nil, rule.includesAllDay || !source.isAllDay, rule.includesFree || source.blocksTime,
              let sourceID = source.externalID else {
            return nil
        }
        // An all-day event is on its day in every time zone, and so is its key.
        let occurrence = source.isAllDay ? floatingDay(of: source.occurrence, calendar: calendar) : source.occurrence
        marker = MirrorMarker(
            ruleID: rule.id,
            sourceID: sourceID,
            occurrence: Int(occurrence.timeIntervalSince1970.rounded())
        )
        guard marker.isReadable else {
            return nil
        }
        // An empty title may come back from an account as something else, and the copy would never settle.
        let titles = [rule.fields.contains(.title) ? source.title : "", rule.placeholderTitle, "Busy"]
        title = titles.map(Self.normalised).first { !$0.isEmpty } ?? ""
        start = source.start
        end = source.end
        isAllDay = source.isAllDay
        location = rule.fields.contains(.location) ? source.location : nil
        let copied = rule.fields.contains(.notes) ? Self.normalised(source.notes) : ""
        notes = copied.isEmpty ? marker.line : copied + "\n\n" + marker.line
    }

    /// Text as accounts are expected to hand it back: one kind of line break, no space around it.
    private static func normalised(_ text: String?) -> String {
        (text ?? "").replacing("\r\n", with: "\n").trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// Whether `event` already is this copy, so that nothing is written. This is the loop guard.
    public func matches(_ event: EventSnapshot, calendar: Calendar) -> Bool {
        // All-day events can differ by seconds between accounts, so they match by day.
        let isSameTime: (Date, Date) -> Bool = { one, other in
            isAllDay
                ? floatingDay(of: one, calendar: calendar) == floatingDay(of: other, calendar: calendar)
                : abs(one.timeIntervalSince(other)) < 1
        }
        return isAllDay == event.isAllDay && isSameTime(start, event.start) && isSameTime(end, event.end)
            && title == Self.normalised(event.title)
            && Self.normalised(location) == Self.normalised(event.location)
            && notes == Self.normalised(event.notes)
    }
}

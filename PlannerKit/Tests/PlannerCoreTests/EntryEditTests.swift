import Foundation
import PlannerCore
import Testing

private let dayLength = 86_400.0
private let day = DateInterval(start: Date(timeIntervalSince1970: 0), duration: dayLength)

/// The entry runs 09:00 to 10:00, is hidden and ticked, and may move to another hour.
/// Moved to hour 33, the next morning, it leaves the day.
@Test(arguments: [(nil, 9.0), (12.0, 12.0), (33.0, nil)] as [(Double?, Double?)])
internal func editsGoOnTopOfTheEntry(movedTo: Double?, expected: Double?) {
    func hour(_ start: Double) -> DateInterval {
        DateInterval(start: day.start + start * 3_600, duration: 3_600)
    }
    let original = TimelineEntry(id: "entry", title: "", interval: hour(9))
    let untouched = TimelineEntry(id: "untouched", title: "")
    var edit = EntryEdit(of: original)
    edit.isHidden = true
    edit.isCompleted = true
    edit.interval = movedTo.map(hour)

    let entries = editedEntries([original, untouched], edits: ["entry": edit], on: day)

    let edited = expected.map { start in
        TimelineEntry(id: "entry", title: "", interval: hour(start), isHidden: true, isCompleted: true)
    }
    #expect(entries == [edited, untouched].compactMap(\.self))
}

import Foundation
import PlannerCore
import Testing

@Test(arguments: [
    ("rule", "ABC-123", 1_798_070_400),
    ("rule", "id|with|bars", -5),
    ("5F3A-11", "040000008200E00074C5B7101A82E008@google.com", 0),
])
internal func markerReadsBackFromItsLine(ruleID: String, sourceID: String, occurrence: Int) {
    let marker = MirrorMarker(ruleID: ruleID, sourceID: sourceID, occurrence: occurrence)

    #expect(marker.isReadable)
    #expect(MirrorMarker(notes: marker.line) == marker)
    #expect(MirrorMarker(notes: "Bring x-rays\r\n\r\n  \(marker.line)  \nSent from my calendar\n") == marker)
}

@Test(arguments: [
    nil,
    "",
    "Bring x-rays",
    "wmbt-mirror:",
    "wmbt-mirror:rule|soon|source",
    "wmbt-mirror:rule|12",
    "wmbt-mirror:|12|source",
    "wmbt-mirror:rule|12|",
    "see wmbt-mirror:rule|12|source",
] as [String?])
internal func ordinaryNotesHoldNoMarker(notes: String?) {
    #expect(MirrorMarker(notes: notes) == nil)
}

@Test(arguments: ["a|b", "a\nb", ""])
internal func ruleIdentifierThatWouldNotReadBackIsNotReadable(ruleID: String) {
    #expect(!MirrorMarker(ruleID: ruleID, sourceID: "source", occurrence: 0).isReadable)
}

@Test
internal func snapshotTellsMirrorFromOrdinaryEvent() {
    let marker = MirrorMarker(ruleID: "rule", sourceID: "source", occurrence: 0)
    let start = Date(timeIntervalSince1970: 0)

    #expect(EventSnapshot(id: "a", title: "Busy", start: start, end: start, notes: marker.line).mirror == marker)
    #expect(EventSnapshot(id: "b", title: "Dentist", start: start, end: start, notes: "Bring x-rays").mirror == nil)
    #expect(EventSnapshot(id: "c", title: "Dentist", start: start, end: start).mirror == nil)
}

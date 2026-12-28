import Foundation
import PlannerCore
import Testing

/// Thursday 24 December 2026, 09:00 UTC.
private let plannedSeconds = 1_798_102_800.0

/// Identifiers as accounts give them: iCloud, Google, Exchange, and one with everything a query could trip on.
@Test(arguments: [
    "5F2B1C3A-9D4E-4F60-8A7B-0C1D2E3F4A5B",
    "abc123@google.com",
    "AAMkAGI2+TG9/3Qa==",
    "a&b=c d#e?f%20g",
    "meeting@google.com@1798102800.0",
    "ярлык",
])
internal func entryLinkRoundTrip(id: String) throws {
    for link in [EntryLink.event(id), .reminder(id)] {
        let url = try #require(link.url)
        // As a note keeps it: text.
        let read = try #require(URL(string: url.absoluteString))

        #expect(EntryLink(read) == link)
    }
}

@Test
internal func entryLinkText() {
    #expect(EntryLink.event("abc@google.com").url?.absoluteString == "planner://event?id=abc@google.com")
    #expect(EntryLink.reminder("5F2B-1C3A").url?.absoluteString == "planner://reminder?id=5F2B-1C3A")
}

/// What Planner Dev wrote into a note is read by Planner, and the other way round.
@Test(arguments: ["planner://reminder?id=a", "planner-dev://reminder?id=a", "PLANNER://reminder?id=a"])
internal func entryLinkReadsBothApps(text: String) throws {
    #expect(EntryLink(try #require(URL(string: text))) == .reminder("a"))
}

@Test(arguments: [
    "planner://day/2026-12-24", "planner://reminder", "planner://reminder?id=", "planner://list?id=a",
    "https://reminder?id=a", "planner://reminder?name=a",
])
internal func entryLinkRefuses(text: String) throws {
    #expect(EntryLink(try #require(URL(string: text))) == nil)
}

@Test
internal func stableIDOfAnOccurrenceSplits() throws {
    let occurrence = try #require(EntryLink.occurrence(ofStableID: "abc@google.com@\(plannedSeconds)"))

    #expect(occurrence.externalID == "abc@google.com")
    #expect(occurrence.moment == Date(timeIntervalSince1970: plannedSeconds))
    // An event that is not of a series: the account's identifier alone.
    #expect(EntryLink.occurrence(ofStableID: "abc@google.com") == nil)
    #expect(EntryLink.occurrence(ofStableID: "5F2B-1C3A") == nil)
}

/// The id a series occurrence is linked by is the one the timeline entry carries.
@Test
internal func stableIDOfASnapshotSplits() throws {
    let planned = Date(timeIntervalSince1970: plannedSeconds)
    let event = EventSnapshot(
        id: "local",
        title: "Standup",
        start: planned + 1,
        end: planned + 2,
        externalID: "abc@google.com",
        occurrence: planned,
        isOfSeries: true
    )
    let stableID = try #require(event.stableID)
    let occurrence = try #require(EntryLink.occurrence(ofStableID: stableID))

    #expect(occurrence.externalID == "abc@google.com")
    #expect(occurrence.moment == planned)
}

/// The link goes on a line of its own at the end of the notes, which stay; notes that hold it already, written by
/// either app, are left as they are.
@Test(arguments: [
    ("", "planner://event?id=abc"),
    ("Buy oat milk", "Buy oat milk\nplanner://event?id=abc"),
    ("Buy oat milk\n", "Buy oat milk\nplanner://event?id=abc"),
    ("Buy oat milk\nplanner://event?id=abc", "Buy oat milk\nplanner://event?id=abc"),
    ("planner-dev://event?id=abc\nBuy oat milk", "planner-dev://event?id=abc\nBuy oat milk"),
    // Inside the markup of an account that keeps notes as HTML, and in any case.
    ("<a href=\"planner://event?id=abc\">Open</a>", "<a href=\"planner://event?id=abc\">Open</a>"),
    ("PLANNER://event?id=abc", "PLANNER://event?id=abc"),
    // Another event, and a reminder of the same id, are other links.
    ("planner://event?id=abcd", "planner://event?id=abcd\nplanner://event?id=abc"),
    ("planner://reminder?id=abc", "planner://reminder?id=abc\nplanner://event?id=abc"),
])
internal func linkIsAddedToNotesOnce(notes: String, expected: String) {
    #expect(EntryLink.event("abc").added(to: notes) == expected)
}

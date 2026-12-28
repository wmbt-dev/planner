import Foundation
import PlannerCore
import Testing

private let safeLink = "https://eur01.safelinks.protection.outlook.com/ap/t-59584e83/?url="
    + "https%3A%2F%2Fteams.microsoft.com%2Fl%2Fmeetup-join%2F19%253ameeting%2F0%3Fcontext%3Dabc&data=05"

@Test(arguments: [
    ("https://acme.zoom.us/j/123?pwd=a.1", "Zoom", "https://acme.zoom.us/j/123?pwd=a.1"),
    ("Join: https://zoom.us/my/sam.", "Zoom", "https://zoom.us/my/sam"),
    ("https://acme.zoomgov.com/j/16", "Zoom", "https://acme.zoomgov.com/j/16"),
    ("meet.google.com/abc-defg-hij", "Meet", "https://meet.google.com/abc-defg-hij"),
    ("<a href=\"https://meet.google.com/abc-defg-hij\">Join</a>", "Meet", "https://meet.google.com/abc-defg-hij"),
    ("Room 4 <https://teams.microsoft.com/meet/42?p=x>", "Teams", "https://teams.microsoft.com/meet/42?p=x"),
    ("https://teams.live.com/meet/42", "Teams", "https://teams.live.com/meet/42"),
    (safeLink, "Teams", "https://teams.microsoft.com/l/meetup-join/19%3ameeting/0?context=abc"),
    ("https://acme.webex.com/acme/j.php?MTID=m1", "Webex", "https://acme.webex.com/acme/j.php?MTID=m1"),
    ("https://acme.webex.com/meet/sam", "Webex", "https://acme.webex.com/meet/sam"),
    ("https://facetime.apple.com/join#v=1&p=x", "FaceTime", "https://facetime.apple.com/join#v=1&p=x"),
    // The first call link wins over other links before it.
    ("https://example.com/agenda https://zoom.us/j/1 https://zoom.us/j/2", "Zoom", "https://zoom.us/j/1"),
])
internal func findsCallLink(text: String, service: String, url: String) {
    let link = CallLink(in: [text])

    #expect(link?.service == service)
    #expect(link?.url.absoluteString == url)
}

@Test(arguments: [
    "",
    "Room 4",
    "https://zoom.us/pricing",
    "https://support.google.com/a/users/answer/9282720",
    "https://meet.google.com/",
    // Lookalike hosts, and a call address inside another site's link.
    "https://evilzoom.us/j/1",
    "https://zoom.us.example.com/j/1",
    "https://example.com/?url=https%3A%2F%2Fzoom.us%2Fj%2F1",
    "ftp://zoom.us/j/1",
])
internal func ignoresOtherText(text: String) {
    #expect(CallLink(in: [text]) == nil)
}

@Test(arguments: [
    ("", ["sam@acme.com"], "?authuser=sam@acme.com"),
    // The attendee address comes first, as a mailto link; the account name is used when it is an address.
    ("", ["mailto:sam@acme.com", "other@acme.com"], "?authuser=sam@acme.com"),
    ("", ["Work", "sam@acme.com"], "?authuser=sam@acme.com"),
    ("", ["sam+cal@acme.com"], "?authuser=sam%2Bcal@acme.com"),
    ("?hs=122&pli=1", ["sam@acme.com"], "?hs=122&pli=1&authuser=sam@acme.com"),
    // Left as it is: an authuser already there, no address.
    ("?authuser=1", ["sam@acme.com"], "?authuser=1"),
    ("", ["Work", "Sam Lee <sam@acme.com>", ""], ""),
    ("", [], ""),
])
internal func meetLinkOpensWithTheAccount(query: String, accounts: [String], opened: String) {
    let meet = "https://meet.google.com/abc-defg-hij"
    // An event without the user as an attendee passes no address first.
    let link = CallLink(in: [meet + query], accounts: [nil] + accounts)

    #expect(link?.url.absoluteString == meet + opened)
}

@Test
internal func otherCallLinksGetNoAccount() {
    let link = CallLink(in: ["https://zoom.us/j/1?pwd=a"], accounts: ["sam@acme.com"])

    #expect(link?.url.absoluteString == "https://zoom.us/j/1?pwd=a")
}

@Test
internal func earlierFieldsWin() {
    let fields = [nil, "https://zoom.us/j/1", "https://meet.google.com/abc-defg-hij"]

    #expect(CallLink(in: fields)?.service == "Zoom")
    #expect(CallLink(in: [nil, nil]) == nil)
}

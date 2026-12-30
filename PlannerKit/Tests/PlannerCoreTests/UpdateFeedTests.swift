import Foundation
import PlannerCore
import Testing

@Test(arguments: [
    ("https://example.com/appcast.xml", true),
    // A build that does not update itself: the key is missing, empty, or its build setting was never filled in.
    (nil, false),
    ("", false),
    ("$(PLANNER_UPDATE_FEED)", false),
    // An update is never fetched over an open connection, or from a file.
    ("http://example.com/appcast.xml", false),
    ("file:///tmp/appcast.xml", false),
    ("https://", false),
])
internal func readsUpdateFeed(value: String?, isFeed: Bool) {
    #expect((UpdateFeed.url(value) != nil) == isFeed)
}

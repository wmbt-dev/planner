import Foundation

/// What `SummaryRequest.text` holds, as far as the tests look.
internal struct SentSummary: Decodable {
    internal struct Day: Decodable {
        internal let date: String
        internal let weekday: String
        internal let weather: String?
        internal let facts: Facts
        internal let entries: [Entry]
    }

    internal struct Facts: Decodable {
        internal let events: Int
        internal let openReminders: Int
        internal let first: String?
        internal let last: String?
        internal let free: [[String: String]]
        internal let overlaps: [[String]]
        internal let needsAnswer: [String]
        internal let overdue: [String]
    }

    internal struct Entry: Decodable {
        internal let id: String
        internal let kind: String
        internal let title: String
        internal let calendar: String?
        internal let place: String?
        internal let call: String?
        internal let done: Bool
        internal let past: Bool
    }

    internal let scope: String
    internal let now: String?
    internal let days: [Day]
}

import Foundation

/// The link to one entry: `planner://event?id=…` or `planner://reminder?id=…`.
///
/// The id is the one the account gave the entry, which is the same on every device of the account; the
/// identifiers EventKit makes up are not. An entry the account has not synced yet has none, and so no link.
public enum EntryLink: Sendable, Hashable {
    /// An event, by `EventSnapshot.stableID`.
    case event(String)
    /// A reminder, by `ReminderItem.externalID`.
    case reminder(String)

    private static let eventHost = "event"
    private static let reminderHost = "reminder"
    private static let idName = "id"
    /// Planner and Planner Dev read the same calendars, so a link the other one wrote into a note is read too.
    private static let schemes: Set = ["planner", "planner-dev"]

    /// The link, in the scheme of this app.
    public var url: URL? {
        var parts = URLComponents()
        parts.scheme = DayLink.scheme
        switch self {
        case .event(let id):
            parts.host = Self.eventHost
            parts.queryItems = [URLQueryItem(name: Self.idName, value: id)]

        case .reminder(let id):
            parts.host = Self.reminderHost
            parts.queryItems = [URLQueryItem(name: Self.idName, value: id)]
        }
        return parts.url
    }

    /// Reads `url`; `nil` when it is not a link to an entry.
    public init?(_ url: URL) {
        let items = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems
        guard Self.schemes.contains(url.scheme?.lowercased() ?? ""),
              let id = items?.first(where: { $0.name == Self.idName })?.value, !id.isEmpty else {
            return nil
        }
        switch url.host() {
        case Self.eventHost:
            self = .event(id)

        case Self.reminderHost:
            self = .reminder(id)

        default:
            return nil
        }
    }

    /// The account's identifier and the planned start in the stable id of an occurrence of a series; `nil` for
    /// the id of an event that is not of a series, which is the account's identifier alone.
    public static func occurrence(ofStableID stableID: String) -> (externalID: String, moment: Date)? {
        guard let split = stableID.lastIndex(of: "@"),
              let seconds = Double(stableID[stableID.index(after: split)...]), split != stableID.startIndex else {
            return nil
        }
        return (String(stableID[..<split]), Date(timeIntervalSince1970: seconds))
    }

    /// The text of a link to an entry in either app's scheme, written in any case. Made on every call: a regular
    /// expression is not Sendable.
    internal static func pattern() -> Regex<Substring> {
        #/planner(?:-dev)?://(?:event|reminder)\?id=[^\s<>"']+/#.ignoresCase()
    }

    /// The links to entries in `text`, in order. Anywhere in it, not only on a line of their own: an account
    /// that keeps notes as HTML wraps the line in tags, or turns it into an anchor that names the link twice.
    public static func links(in text: String) -> [Self] {
        text.matches(of: pattern()).compactMap { match in URL(string: String(match.output)).flatMap { Self($0) } }
    }

    /// `notes` with the link on a line of its own at the end; as they are when they hold the link already, in
    /// either app's scheme.
    public func added(to notes: String) -> String {
        guard !Self.links(in: notes).contains(self), let line = url?.absoluteString else {
            return notes
        }
        return notes.isEmpty || notes.hasSuffix("\n") ? notes + line : notes + "\n" + line
    }
}

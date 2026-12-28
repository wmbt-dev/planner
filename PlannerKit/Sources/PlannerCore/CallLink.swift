import Foundation

/// A video call link found in an event.
public struct CallLink: Sendable, Hashable {
    /// Matched against the lowercased host followed by the path.
    private static let services = [
        ("Zoom", #"^([\w-]+\.)*(zoom\.us|zoomgov\.com)/(j|my|w)/."#),
        ("Meet", #"^meet\.google\.com/(\w{3}-\w{4}-\w{3}|lookup/.)"#),
        ("Teams", #"^teams\.(microsoft|live)\.com/(l/meetup-join|meet)/."#),
        ("Webex", #"^([\w-]+\.)*webex\.com/(meet/.|join/.|.*/j\.php)"#),
        ("FaceTime", #"^facetime\.apple\.com/join"#),
    ]

    /// A piece of every known service's host. Text without one is not searched for links: the link detector
    /// is slow, and a year of events has thousands of notes.
    private static let hints = ["zoom", "meet.google", "teams.", "webex", "facetime"]
    /// Made once: making one costs as much as a search. A regular expression may be used from any thread.
    nonisolated(unsafe) private static let detector = try? NSDataDetector(
        types: NSTextCheckingResult.CheckingType.link.rawValue
    )

    /// Name shown on the Join button, such as "Zoom".
    public let service: String
    /// Always https, on the host of a known service.
    public let url: URL

    /// Finds the first link to a known call service, searching `fields` in order. `nil` when there is none.
    ///
    /// A Google Meet link gets the first of `accounts` that is an e-mail address as its `authuser`, so the
    /// browser joins with the account the event belongs to and not the first signed-in one.
    public init?(in fields: [String?], accounts: [String?] = []) {
        guard let match = fields.lazy.compactMap(\.self).flatMap(Self.links).compactMap(Self.match).first else {
            return nil
        }
        service = match.0
        url = match.0 == "Meet" ? Self.signedIn(match.1, as: accounts) : match.1
    }

    /// Adds `authuser` unless the link already has one. Other query items are kept.
    private static func signedIn(_ link: URL, as accounts: [String?]) -> URL {
        let addresses = accounts.lazy.compactMap { $0?.replacing("mailto:", with: "") }
        guard let account = addresses.first(where: { $0.wholeMatch(of: /[^@\s]+@[^@\s]+/) != nil }),
              var parts = URLComponents(url: link, resolvingAgainstBaseURL: false),
              parts.queryItems?.contains(where: { $0.name == "authuser" }) != true else {
            return link
        }
        parts.queryItems = (parts.queryItems ?? []) + [URLQueryItem(name: "authuser", value: account)]
        // URLComponents leaves "+" as it is, and a browser reads that as a space.
        parts.percentEncodedQuery = parts.percentEncodedQuery?.replacing("+", with: "%2B")
        return parts.url ?? link
    }

    private static func links(in text: String) -> [URL] {
        guard hints.contains(where: { text.range(of: $0, options: .caseInsensitive) != nil }) else {
            return []
        }
        let range = NSRange(text.startIndex..., in: text)
        return detector?.matches(in: text, range: range).compactMap(\.url) ?? []
    }

    private static func match(_ link: URL) -> (String, URL)? {
        guard var parts = URLComponents(url: unwrapped(link), resolvingAgainstBaseURL: false),
              ["http", "https"].contains(parts.scheme?.lowercased()),
              let host = parts.host?.lowercased() else {
            return nil
        }
        // A link written without a scheme is detected as http.
        parts.scheme = "https"
        let address = host + parts.percentEncodedPath
        guard let known = services.first(where: { address.range(of: $0.1, options: .regularExpression) != nil }),
              let secureLink = parts.url else {
            return nil
        }
        return (known.0, secureLink)
    }

    /// Outlook wraps links in a Safe Links redirect that carries the real address in its `url` parameter.
    private static func unwrapped(_ link: URL) -> URL {
        guard link.host()?.lowercased().hasSuffix(".safelinks.protection.outlook.com") == true,
              let query = URLComponents(url: link, resolvingAgainstBaseURL: false)?.queryItems,
              let target = query.first(where: { $0.name == "url" })?.value else {
            return link
        }
        return URL(string: target) ?? link
    }
}

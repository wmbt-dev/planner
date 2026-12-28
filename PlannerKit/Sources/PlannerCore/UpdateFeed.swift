import Foundation

/// Where a Mac build that updates itself looks for new versions. Other builds carry no address.
public enum UpdateFeed {
    /// The Info.plist key the address is read from.
    public static let infoKey = "SUFeedURL"

    /// The feed address in an Info.plist value, or nil when the build has none. Only a secure address counts.
    public static func url(_ value: String?) -> URL? {
        guard let value, let url = URL(string: value), url.scheme == "https", url.host() != nil else {
            return nil
        }
        return url
    }
}

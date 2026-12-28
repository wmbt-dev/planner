import Foundation

/// Apple's attribution for its weather data: the Apple Weather mark and the page that names the data sources.
public struct WeatherCredit: Sendable, Hashable {
    /// Apple's page of data sources, for when the service does not answer with its own link.
    public static let legalPage = URL(string: "https://weatherkit.apple.com/legal-attribution.html")

    /// The picture of the mark for a light appearance.
    public let lightMark: URL
    /// The picture of the mark for a dark appearance.
    public let darkMark: URL
    /// The page that names the sources of the data.
    public let legalPage: URL

    /// The attribution with its two marks and its link.
    public init(lightMark: URL, darkMark: URL, legalPage: URL) {
        self.lightMark = lightMark
        self.darkMark = darkMark
        self.legalPage = legalPage
    }
}

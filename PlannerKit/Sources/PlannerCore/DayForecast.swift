import Foundation

/// The weather forecast of one day: what the day headers show.
public struct DayForecast: Sendable, Hashable {
    /// What a forecast says beyond the condition and the temperatures; each part only when the service has it.
    public struct Details: Sendable, Hashable {
        /// The chance of rain or snow, from 0 to 1.
        public var precipitationChance: Double?
        /// The wind's speed.
        public var wind: Measurement<UnitSpeed>?
        /// When the sun rises.
        public var sunrise: Date?
        /// When the sun sets.
        public var sunset: Date?

        /// No details.
        public init() {
            // Each part is set by whoever has it.
        }
    }

    /// The user defaults key of the Weather setting; off until the user turns it on.
    public static let defaultsKey = "showsWeather"
    /// Seconds a fetched forecast is good for.
    public static let refreshInterval = 3_600.0

    /// Any moment of the day the forecast is for.
    public let date: Date
    /// The SF Symbol of the day's condition, such as "cloud.rain".
    public let symbolName: String
    /// The condition in words, such as "Rain", for VoiceOver.
    public let condition: String
    /// The day's highest temperature.
    public let high: Measurement<UnitTemperature>
    /// The day's lowest temperature.
    public let low: Measurement<UnitTemperature>
    /// The details beyond the header's line, for the forecast's popover.
    public var details = Details()

    /// The forecast of the day of `date`.
    public init(
        date: Date,
        symbolName: String,
        condition: String,
        high: Measurement<UnitTemperature>,
        low: Measurement<UnitTemperature>
    ) {
        self.date = date
        self.symbolName = symbolName
        self.condition = condition
        self.high = high
        self.low = low
    }

    /// The forecasts by the start of their day in `calendar`; of two for one day the first stays.
    public static func byDay(_ forecasts: [Self], calendar: Calendar) -> [Date: Self] {
        // shortcut: a day is the calendar's, not the forecast place's; matters only when the device's time zone
        // is not the one it is in, key by the place's zone when a chosen city comes.
        Dictionary(forecasts.map { (calendar.startOfDay(for: $0.date), $0) }) { first, _ in first }
    }

    /// Whether a forecast fetched at `fetched` has to be fetched again at `now`: there is none, it is older than
    /// `refreshInterval`, or the day has changed since.
    public static func isStale(fetched: Date?, now: Date, calendar: Calendar) -> Bool {
        guard let fetched else {
            return true
        }
        return now.timeIntervalSince(fetched) >= refreshInterval || !calendar.isDate(fetched, inSameDayAs: now)
    }

    /// The high and the low in whole degrees of the unit `locale` uses for weather, such as "70°" or "21°C".
    public func temperatures(locale: Locale = .autoupdatingCurrent) -> (high: String, low: String) {
        let style = Measurement<UnitTemperature>.FormatStyle
            .measurement(width: .narrow, usage: .weather, numberFormatStyle: .number.precision(.fractionLength(0)))
            .locale(locale)
        return (high.formatted(style), low.formatted(style))
    }

    /// The forecast as VoiceOver says it, such as "Rain, high 21°, low 12°".
    public func spoken(locale: Locale = .autoupdatingCurrent) -> String {
        let degrees = temperatures(locale: locale)
        return "\(condition), high \(degrees.high), low \(degrees.low)"
    }
}

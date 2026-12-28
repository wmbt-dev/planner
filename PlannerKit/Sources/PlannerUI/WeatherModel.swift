import Foundation
import Observation
import PlannerCore
import WeatherStore

/// The forecast the day headers show, one for the whole app. Empty while the Weather setting is off.
@MainActor
@Observable
internal final class WeatherModel {
    internal static let shared = WeatherModel()

    /// The forecasts by the start of their day.
    private var days: [Date: DayForecast] = [:]
    /// The town the forecast is for.
    internal private(set) var city: String?
    private let store = AppleWeather()

    /// The forecast of `day`, if there is one.
    internal func forecast(on day: Date) -> DayForecast? {
        days[Calendar.current.startOfDay(for: day)]
    }

    /// Takes over the forecast when the setting is on, and drops it without a fetch when it is off.
    internal func refresh(isOn: Bool) async {
        days = isOn ? DayForecast.byDay(await store.forecast(), calendar: .current) : [:]
        city = isOn ? await store.city : nil
    }

    /// Where the device is, see `AppleWeather.coordinate()`; asks for the location the first time.
    internal func coordinate() async -> Coordinate? {
        await store.coordinate()
    }

    /// Apple's attribution, see `AppleWeather.credit()`.
    internal func credit() async -> WeatherCredit? {
        await store.credit()
    }

    deinit {
        // Nothing to release; SwiftLint's required_deinit wants it stated.
    }
}

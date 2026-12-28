import CoreLocation
import Foundation
import MapKit
import PlannerCore
import WeatherKit

/// Apple Weather for where the device is. The only code that imports WeatherKit and CoreLocation; only
/// Sendable snapshots leave it. Every failure is quiet: without the WeatherKit capability, a location or the
/// user's permission there is no forecast.
public actor AppleWeather {
    /// The last forecast and when it was fetched.
    private var cached: (fetched: Date, days: [DayForecast])?
    /// The town the last forecast is for, when the system could name it.
    public private(set) var city: String?
    /// Kept for as long as the service: the system takes its permission prompt down with the manager that asked.
    private let locations = CLLocationManager()

    /// Creates the service; nothing is asked or fetched until `forecast()` is called.
    public init() {
        // Nothing to set up.
    }

    /// The daily forecast for the device's location, about ten days from today; empty when there is none. Asks
    /// for the location while the app is in use the first time. Fetches at most once an hour and once a day changes.
    public func forecast() async -> [DayForecast] {
        // shortcut: two calls at once both fetch, share one task when more than the root view asks.
        if let cached, !DayForecast.isStale(fetched: cached.fetched, now: .now, calendar: .current) {
            return cached.days
        }
        guard let location = await currentLocation() else {
            return []
        }
        do {
            let daily = try await WeatherService.shared.weather(for: location, including: .daily)
            let days = daily.map { day in
                var forecast = DayForecast(
                    date: day.date,
                    symbolName: day.symbolName,
                    condition: day.condition.description,
                    high: day.highTemperature,
                    low: day.lowTemperature
                )
                forecast.details.precipitationChance = day.precipitationChance
                forecast.details.wind = day.wind.speed
                forecast.details.sunrise = day.sun.sunrise
                forecast.details.sunset = day.sun.sunset
                return forecast
            }
            let places = try? await MKReverseGeocodingRequest(location: location)?.mapItems
            city = places?.first?.addressRepresentations?.cityName
            cached = (.now, days)
            return days
        } catch {
            return []
        }
    }

    /// Where the device is, for the travel time to an event: the same question and permission as the forecast's.
    public func coordinate() async -> Coordinate? {
        await currentLocation().map { Coordinate(latitude: $0.coordinate.latitude, longitude: $0.coordinate.longitude) }
    }

    /// Apple's mark and legal link, to show wherever its weather is; `nil` when the service does not answer.
    public func credit() async -> WeatherCredit? {
        do {
            let attribution = try await WeatherService.shared.attribution
            return WeatherCredit(
                lightMark: attribution.combinedMarkLightURL,
                darkMark: attribution.combinedMarkDarkURL,
                legalPage: attribution.legalPageURL
            )
        } catch {
            return nil
        }
    }

    /// Where the device is, or `nil` when the user or the system does not allow the app to know.
    private func currentLocation() async -> CLLocation? {
        // Asks only if the user has not decided yet. Not a CLServiceSession: the Mac has none.
        locations.requestWhenInUseAuthorization()
        do {
            for try await update in CLLocationUpdate.liveUpdates() {
                if let location = update.location {
                    return location
                }
                if update.authorizationDenied || update.authorizationDeniedGlobally || update.authorizationRestricted {
                    return nil
                }
            }
        } catch {
            return nil
        }
        return nil
    }
}

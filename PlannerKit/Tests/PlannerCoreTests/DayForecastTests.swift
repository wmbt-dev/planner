import Foundation
import PlannerCore
import Testing

private let year = 2_026
private let december = 12
private let minute = 60.0

private func berlin() throws -> Calendar {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = try #require(TimeZone(identifier: "Europe/Berlin"))
    return calendar
}

private func forecast(on date: Date, symbol: String = "sun.max", high: Double = 20, low: Double = 10) -> DayForecast {
    DayForecast(
        date: date,
        symbolName: symbol,
        condition: "Clear",
        high: Measurement(value: high, unit: .celsius),
        low: Measurement(value: low, unit: .celsius)
    )
}

/// A fetch at 23:30 in Berlin on 26 December 2026, asked about some minutes later.
@Test(arguments: [(0.0, false), (29.0, false), (30.0, true), (59.0, true), (60.0, true), (600.0, true)])
internal func forecastIsStaleAfterAnHourOrMidnight(minutes: Double, expected: Bool) throws {
    let calendar = try berlin()
    let fetched = try #require(
        calendar.date(from: DateComponents(year: year, month: december, day: 26, hour: 23, minute: 30))
    )

    #expect(
        DayForecast.isStale(fetched: fetched, now: fetched.addingTimeInterval(minutes * minute), calendar: calendar)
            == expected
    )
}

/// A fetch at 09:00, well before midnight: only the hour counts.
@Test(arguments: [(59.0, false), (60.0, true), (61.0, true)])
internal func forecastIsStaleAfterAnHour(minutes: Double, expected: Bool) throws {
    let calendar = try berlin()
    let fetched = try #require(calendar.date(from: DateComponents(year: year, month: december, day: 26, hour: 9)))

    #expect(
        DayForecast.isStale(fetched: fetched, now: fetched.addingTimeInterval(minutes * minute), calendar: calendar)
            == expected
    )
}

@Test
internal func noForecastIsStale() throws {
    #expect(DayForecast.isStale(fetched: nil, now: .now, calendar: try berlin()))
}

@Test
internal func forecastsAreFoundByTheStartOfTheirDay() throws {
    let calendar = try berlin()
    let noon = try #require(calendar.date(from: DateComponents(year: year, month: december, day: 26, hour: 12)))
    let evening = try #require(calendar.date(byAdding: .hour, value: 8, to: noon))
    let nextDay = try #require(calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: noon)))

    let byDay = DayForecast.byDay(
        [forecast(on: noon), forecast(on: evening, symbol: "moon"), forecast(on: nextDay, symbol: "cloud")],
        calendar: calendar
    )

    #expect(byDay.count == 2)
    #expect(byDay[calendar.startOfDay(for: noon)]?.symbolName == "sun.max")
    #expect(byDay[nextDay]?.symbolName == "cloud")
    #expect(byDay[noon] == nil)
    #expect(DayForecast.byDay([], calendar: calendar).isEmpty)
}

/// 20.4 °C and -3.6 °C: Fahrenheit in the United States, Celsius in Germany, whole degrees in both,
/// each written the way the locale writes a temperature.
@Test(arguments: [("en_US", "69°", "26°"), ("de_DE", "20 °C", "-4 °C"), ("en_GB", "20°C", "-4°C")])
internal func temperaturesFollowTheLocale(locale: String, high: String, low: String) {
    let day = forecast(on: .now, high: 20.4, low: -3.6)

    let degrees = day.temperatures(locale: Locale(identifier: locale))

    #expect(degrees.high == high)
    #expect(degrees.low == low)
    #expect(day.spoken(locale: Locale(identifier: locale)) == "Clear, high \(high), low \(low)")
}

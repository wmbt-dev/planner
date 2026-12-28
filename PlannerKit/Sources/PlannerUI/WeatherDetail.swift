import PlannerCore
import SwiftUI

/// A day's forecast spelled out, for the popover of its badge: the town, the condition and what else is known.
internal struct WeatherDetail: View {
    private static let symbolSize = 40.0
    private static let spacing = 10.0
    private static let rowSpacing = 2.0

    internal let forecast: DayForecast
    internal let city: String?

    /// What else the service says of the day, a line each.
    private var facts: some View {
        Grid(alignment: .leading, verticalSpacing: Self.rowSpacing) {
            if let chance = forecast.details.precipitationChance {
                row("Precipitation", chance.formatted(.percent.precision(.fractionLength(0))))
            }
            if let wind = forecast.details.wind {
                row("Wind", wind.formatted(.measurement(width: .abbreviated, usage: .wind)))
            }
            if let sunrise = forecast.details.sunrise {
                row("Sunrise", sunrise.formatted(date: .omitted, time: .shortened))
            }
            if let sunset = forecast.details.sunset {
                row("Sunset", sunset.formatted(date: .omitted, time: .shortened))
            }
        }
        .font(.callout)
    }

    internal var body: some View {
        let degrees = forecast.temperatures()
        VStack(alignment: .leading, spacing: Self.spacing) {
            VStack(alignment: .leading) {
                if let city {
                    Text(city)
                        .font(.headline)
                }
                Text(forecast.date, format: .dateTime.weekday(.wide).day().month(.wide))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            HStack(spacing: Self.spacing) {
                Image(systemName: forecast.symbolName)
                    .symbolRenderingMode(.multicolor)
                    .foregroundStyle(.secondary)
                    .font(.system(size: Self.symbolSize))
                    .accessibilityHidden(true)
                VStack(alignment: .leading) {
                    Text(forecast.condition)
                        .font(.title3)
                    Text("High \(degrees.high) · Low \(degrees.low)")
                        .foregroundStyle(.secondary)
                }
            }
            facts
        }
        .padding()
        .fixedSize()
    }

    private func row(_ name: LocalizedStringKey, _ value: String) -> some View {
        GridRow {
            Text(name)
                .foregroundStyle(.secondary)
            Text(value)
                .monospacedDigit()
        }
    }
}

import PlannerCore
import SwiftUI

/// The forecast of a day in its header: the condition's symbol with the high and the low, or as much of it as
/// fits. Nothing when there is no forecast for the day.
internal struct WeatherBadge: View {
    private static let spacing = 3.0

    internal let day: Date
    /// The high and low in small type over a larger symbol, for the corner of a day's column header.
    internal var isStacked = false
    /// Larger type, to stand beside the large title.
    internal var isLarge = false

    @Environment(\.colorScheme)
    private var colorScheme
    @State private var showsDetail = false

    private var symbol: some View {
        Image(systemName: WeatherModel.shared.forecast(on: day)?.symbolName ?? "")
            // A filled cloud is white, so on a light background the outline is drawn instead.
            .symbolVariant(colorScheme == .dark ? .fill : .none)
            .symbolRenderingMode(.multicolor)
            .foregroundStyle(.secondary)
            .accessibilityHidden(true)
    }

    internal var body: some View {
        if let forecast = WeatherModel.shared.forecast(on: day) {
            let degrees = forecast.temperatures()
            Group {
                if isStacked {
                    stacked(forecast, degrees: degrees)
                } else {
                    inline(forecast, degrees: degrees)
                }
            }
            // A click or a tap spells the forecast out.
            .contentShape(.rect)
            #if os(macOS)
            .pointerStyle(.link)
            #endif
            .onTapGesture { showsDetail.toggle() }
            .accessibilityAddTraits(.isButton)
            .popover(isPresented: $showsDetail) {
                WeatherDetail(forecast: forecast, city: WeatherModel.shared.city)
                    .presentationCompactAdaptation(.popover)
            }
        }
    }

    private func stacked(_ forecast: DayForecast, degrees: (high: String, low: String)) -> some View {
        VStack(alignment: .trailing, spacing: Self.spacing) {
            // Bare degrees: the unit's letter is one too many in a column's corner.
            Text([degrees.high, degrees.low].map { $0.filter { !$0.isLetter && !$0.isWhitespace } }
                .joined(separator: "/"))
                .font(isLarge ? .subheadline : .caption2)
                .foregroundStyle(.secondary)
                .monospacedDigit()
            symbol
                .font(isLarge ? .title2 : .title3)
        }
        .lineLimit(1)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(forecast.spoken())
    }

    private func inline(_ forecast: DayForecast, degrees: (high: String, low: String)) -> some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: Self.spacing) {
                symbol
                Text(degrees.high)
                Text(degrees.low)
                    .foregroundStyle(.secondary)
            }
            HStack(spacing: Self.spacing) {
                symbol
                Text(degrees.high)
            }
            symbol
        }
        .font(.caption)
        .fontWeight(.regular)
        .monospacedDigit()
        .lineLimit(1)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(forecast.spoken())
    }
}

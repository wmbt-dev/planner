import PlannerCore
import SwiftUI

/// The settings section for the weather in the day headers: the switch, and with it Apple's attribution.
internal struct WeatherSection: View {
    private static let markHeight = 14.0

    @AppStorage(DayForecast.defaultsKey)
    private var isOn = false
    @Environment(\.colorScheme)
    private var colorScheme
    @State private var credit: WeatherCredit?

    /// The trademark in text, for when Apple's picture of it does not load.
    private var markText: some View {
        Text(verbatim: "\u{F8FF} Weather")
            .accessibilityLabel("Apple Weather")
    }

    internal var body: some View {
        Section {
            Toggle("Weather", isOn: $isOn)
            if isOn {
                attribution
            }
        } footer: {
            Text("""
                Shows the forecast for where you are in the day headers and the agenda. \
                Turning it on asks for your location.
                """)
        }
        .task(id: isOn) {
            credit = isOn ? await WeatherModel.shared.credit() : nil
        }
    }

    /// The Apple Weather mark and the link to the data sources, as WeatherKit requires beside its data.
    private var attribution: some View {
        HStack {
            if let credit {
                AsyncImage(url: colorScheme == .dark ? credit.darkMark : credit.lightMark) { image in
                    image
                        .resizable()
                        .scaledToFit()
                        .accessibilityLabel("Apple Weather")
                } placeholder: {
                    markText
                }
                .frame(height: Self.markHeight)
            } else {
                markText
            }
            Spacer()
            if let page = credit?.legalPage ?? WeatherCredit.legalPage {
                Link("Data Sources", destination: page)
            }
        }
    }
}

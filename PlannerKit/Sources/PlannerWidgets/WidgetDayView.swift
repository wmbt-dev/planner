import PlannerCore
import SwiftUI
import WidgetKit

/// The widget in each of its shapes.
internal struct WidgetDayView: View {
    private static let spacing = 4.0
    private static let columnSpacing = 12.0
    private static let weatherHeight = 16.0
    private static let wombatHeight = 64.0
    private static let wombatOpacity = 0.5
    /// The app the extension is in: two folders up from `Planner.app/PlugIns/Widgets.appex`.
    private static let appBundle = Bundle(
        url: Bundle.main.bundleURL.deletingLastPathComponent().deletingLastPathComponent()
    )
    private static let degreesSize = 10.0

    internal let snapshot: DaySnapshot

    @Environment(\.widgetFamily)
    private var family
    @Environment(\.colorScheme)
    private var colorScheme

    private var day: WidgetDay {
        snapshot.day
    }

    private var leftText: String {
        day.leftCount == 0 ? "Nothing left today" : "\(day.leftCount) left today"
    }

    /// "3 more", or `nil` when everything is listed.
    private var footnote: String? {
        day.moreCount > 0 ? "\(day.moreCount) more" : nil
    }

    private var weekday: some View {
        Text(snapshot.date, format: .dateTime.weekday(family == .systemLarge ? .wide : .abbreviated))
            .font(.caption.weight(.semibold))
            .textCase(.uppercase)
            .foregroundStyle(.red)
    }

    private var dayNumber: some View {
        Text(snapshot.date, format: .dateTime.day())
            .font(family == .systemMedium ? .largeTitle : .title2)
            .fontWeight(.semibold)
    }

    /// The day's forecast: its symbol and the high and low.
    @ViewBuilder private var weather: some View {
        if let forecast = snapshot.weather {
            // The cloud and the low stand on the date's baseline.
            HStack(alignment: .lastTextBaseline, spacing: Self.spacing) {
                // A filled cloud is white: lost on a light widget.
                Image(systemName: forecast.symbolName)
                    .resizable()
                    .scaledToFit()
                    .symbolVariant(colorScheme == .dark ? .fill : .none)
                    .symbolRenderingMode(.multicolor)
                    .foregroundStyle(.secondary)
                    .frame(height: Self.weatherHeight)
                    .accessibilityHidden(true)
                VStack(alignment: .trailing, spacing: 0) {
                    Text(forecast.high)
                        .fontWeight(.bold)
                    Text(forecast.low)
                        .foregroundStyle(.secondary)
                }
            }
            .font(.system(size: Self.degreesSize, weight: .semibold))
            .lineLimit(1)
            .fixedSize()
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(forecast.spoken)
        }
    }

    private var nothingLeft: some View {
        Text(leftText)
            .font(.caption)
            .foregroundStyle(.secondary)
    }

    @ViewBuilder private var rows: some View {
        if day.rows.isEmpty {
            if let mood = day.mood, let style = snapshot.wombat {
                // The drawings are in the app's asset catalog, which the extension has no copy of.
                Image(mood.imageName(in: style), bundle: Self.appBundle)
                    .resizable()
                    .scaledToFit()
                    .frame(maxHeight: Self.wombatHeight)
                    .foregroundStyle(.secondary)
                    .opacity(Self.wombatOpacity)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .accessibilityLabel(leftText)
            } else {
                nothingLeft
            }
        }
        ForEach(day.rows) { entry in
            WidgetRow(entry: entry, tint: tint(of: entry))
        }
    }

    @ViewBuilder private var footer: some View {
        if let footnote {
            Text(footnote)
                .font(.caption2)
                .foregroundStyle(.secondary)
                .lineLimit(1)
        }
    }

    /// Small and large: the date on a line, then the rows.
    private var stacked: some View {
        VStack(alignment: .leading, spacing: Self.spacing) {
            HStack(alignment: .lastTextBaseline, spacing: Self.spacing) {
                HStack(alignment: .firstTextBaseline, spacing: Self.spacing) {
                    dayNumber
                    weekday
                }
                .accessibilityElement(children: .combine)
                // The date keeps its room; the weather takes what is left.
                .layoutPriority(1)
                Spacer(minLength: 0)
                weather
            }
            rows
            Spacer(minLength: 0)
            footer
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    /// Medium: the date in a column of its own, beside the rows.
    private var sideBySide: some View {
        HStack(alignment: .top, spacing: Self.columnSpacing) {
            VStack(alignment: .leading, spacing: 0) {
                weekday
                dayNumber
                weather
                Spacer(minLength: 0)
                footer
            }
            VStack(alignment: .leading, spacing: Self.spacing) {
                rows
                Spacer(minLength: 0)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    /// The Lock Screen rectangle: the next event, or what is left when there is none.
    @ViewBuilder private var nextEvent: some View {
        if let entry = day.rows.first, let interval = entry.interval {
            VStack(alignment: .leading, spacing: 0) {
                Text(entry.title)
                    .font(.headline)
                    .widgetAccentable()
                Text(interval.start..<interval.end, format: .interval.hour().minute())
                Text(entry.location ?? leftText)
                    .foregroundStyle(.secondary)
            }
            .lineLimit(1)
            .frame(maxWidth: .infinity, alignment: .leading)
        } else {
            Text(leftText)
        }
    }

    private var leftCircle: some View {
        ZStack {
            AccessoryWidgetBackground()
            VStack(spacing: 0) {
                Text(day.leftCount, format: .number)
                    .font(.title2.weight(.semibold))
                    .widgetAccentable()
                Text("left")
                    .font(.caption2)
            }
        }
        .accessibilityElement()
        .accessibilityLabel(leftText)
    }

    /// What a tap outside a row's own target opens: the day; on the Lock Screen rectangle, the event it shows.
    private var tapURL: URL? {
        #if os(iOS)
        if family == .accessoryRectangular, let link = day.rows.first?.stableID.flatMap({ EntryLink.event($0).url }) {
            return link
        }
        #endif
        return DayLink.url(for: snapshot.date, calendar: .current)
    }

    internal var body: some View {
        Group {
            if let message = snapshot.message {
                Text(message)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            } else {
                switch family {
                case .systemMedium:
                    sideBySide

                #if os(iOS)
                case .accessoryRectangular:
                    nextEvent

                case .accessoryCircular:
                    leftCircle

                case .accessoryInline:
                    Label(leftText, systemImage: "calendar")
                #endif

                default:
                    stacked
                }
            }
        }
        .widgetURL(tapURL)
    }

    /// The colour of the entry's first calendar, as on the timeline.
    private func tint(of entry: PlannerCore.TimelineEntry) -> Color {
        entry.calendarIDs.lazy.compactMap { snapshot.colors[$0] }.first.map { Color(hex: $0) } ?? .secondary
    }
}

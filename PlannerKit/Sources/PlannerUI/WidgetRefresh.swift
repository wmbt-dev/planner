import PlannerCore
import SwiftUI
import WidgetKit

/// Keeps the widgets in step with the app: when the app leaves the screen it hands them the saved state and has
/// them read the day again. Opens what a link to the app names: the day a widget was tapped on, or an entry.
internal struct WidgetRefresh: ViewModifier {
    internal let model: DayModel

    @Environment(\.scenePhase)
    private var scenePhase

    internal func body(content: Content) -> some View {
        content
            .onChange(of: scenePhase) {
                if scenePhase != .active, model.showsRealData {
                    WidgetShare.publish()
                    WidgetShare.publish(weather: WeatherModel.shared.forecast(on: .now))
                    WidgetCenter.shared.reloadAllTimelines()
                    Task { await BackgroundRefresh.schedule() }
                }
            }
            .onOpenURL { url in
                if let day = DayLink.day(from: url, calendar: .current) {
                    model.show(day)
                } else if let link = EntryLink(url) {
                    Task { await model.open(link) }
                }
            }
    }
}

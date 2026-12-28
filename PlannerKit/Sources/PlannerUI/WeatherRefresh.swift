import Combine
import PlannerCore
import SwiftUI

/// Keeps the forecast up to date while the Weather setting is on: once now, every hour, and when the day changes.
internal struct WeatherRefresh: ViewModifier {
    @AppStorage(DayForecast.defaultsKey)
    private var isOn = false
    @State private var dayChanges = 0

    internal func body(content: Content) -> some View {
        content
            .onReceive(
                NotificationCenter.default.publisher(for: .NSCalendarDayChanged).receive(on: RunLoop.main)
            ) { _ in dayChanges += 1 }
            .task(id: [isOn ? 1 : 0, dayChanges]) {
                repeat {
                    await WeatherModel.shared.refresh(isOn: isOn)
                    try? await Task.sleep(for: .seconds(DayForecast.refreshInterval))
                } while isOn && !Task.isCancelled
            }
    }
}

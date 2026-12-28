import PlannerWidgets
import SwiftUI
import WidgetKit

/// The widget extension: it only hosts the widget from `PlannerWidgets`, as the app only hosts `PlannerUI`.
@main
internal struct PlannerWidgetsBundle: WidgetBundle {
    internal var body: some Widget {
        PlannerWidget()
    }
}

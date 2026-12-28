import Foundation
import PlannerCore
import WidgetKit

/// One moment of the widget's timeline.
internal struct DaySnapshot: WidgetKit.TimelineEntry {
    internal let date: Date
    internal let day: WidgetDay
    /// Colour of each calendar and reminder list as 0xRRGGBB, by its id.
    internal let colors: [String: UInt32]
    /// Shown in place of the day when the widget cannot read it.
    internal var message: String?
    /// Today's forecast, when the app has handed one over.
    internal var weather: WidgetShare.Weather?
    /// The style of the wombat for a day with nothing left, when the user wants one in the widgets.
    internal var wombat: WombatStyle?
}

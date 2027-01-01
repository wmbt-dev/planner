#if os(macOS)
import SwiftUI

/// The Mac's menu bar item: what is left of today, Join for the meeting that is on or next, and the way back to
/// the app. Add it to the app's scenes.
public struct PlannerMenuBar: Scene {
    private let model: DayModel

    public var body: some Scene {
        MenuBarExtra("Planner", systemImage: "calendar") {
            MenuBarContent(model: model)
        }
    }

    /// The menu bar item of the app that shows `model`.
    public init(model: DayModel) {
        self.model = model
    }
}
#endif

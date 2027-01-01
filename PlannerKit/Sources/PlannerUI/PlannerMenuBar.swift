#if os(macOS)
import SwiftUI

/// The Mac's menu bar item: what is left of today, Join for the meeting that is on or next, and the way back to
/// the app. Add it to the app's scenes.
public struct PlannerMenuBar: Scene {
    private let model: DayModel
    /// Also turned off by the system when the user drags the item out of the menu bar.
    @AppStorage(PlannerAppDelegate.showsMenuBarKey)
    private var isShown = true

    public var body: some Scene {
        MenuBarExtra("Planner", systemImage: "calendar", isInserted: $isShown) {
            MenuBarContent(model: model)
        }
        // Hidden while the app was in the menu bar only: back to the Dock, or nothing of it would be left to see.
        .onChange(of: isShown) {
            if !isShown {
                PlannerAppDelegate.showInDock()
            }
        }
    }

    /// The menu bar item of the app that shows `model`.
    public init(model: DayModel) {
        self.model = model
    }
}
#endif

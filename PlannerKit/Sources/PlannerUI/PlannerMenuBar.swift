#if os(macOS)
import PlannerCore
import SwiftUI

/// The Mac's menu bar item: what is left of today, Join for the meeting that is on or next, and the way back to
/// the app. Add it to the app's scenes.
public struct PlannerMenuBar: Scene {
    /// The height of an icon in the menu bar, in points.
    private static let iconSide = 18.0

    private let model: DayModel
    /// Also turned off by the system when the user drags the item out of the menu bar.
    @AppStorage(PlannerAppDelegate.showsMenuBarKey)
    private var isShown = true
    @AppStorage(PlannerAppDelegate.menuBarWombatKey)
    private var isWombat = false

    /// The calm line wombat of the app's asset catalog at the size of a menu bar icon, as a template, so the
    /// menu bar tints it for light and dark. `nil` if the drawing is missing.
    private var wombat: NSImage? {
        let name = WombatMood.nothingPlanned.imageName(in: .line)
        guard let icon = NSImage(named: name)?.copy() as? NSImage else {
            return nil
        }
        icon.size = NSSize(width: Self.iconSide, height: Self.iconSide)
        icon.isTemplate = true
        return icon
    }

    public var body: some Scene {
        MenuBarExtra(isInserted: $isShown) {
            MenuBarContent(model: model)
        } label: {
            if isWombat, let wombat {
                Image(nsImage: wombat)
                    .accessibilityLabel("Planner")
            } else {
                Label("Planner", systemImage: "calendar")
            }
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

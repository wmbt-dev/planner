#if os(macOS)
import PlannerCore
import SwiftUI

/// The Mac's menu bar item: what is left of today, Join for the meeting that is on or next, and the way back to
/// the app. Add it to the app's scenes.
public struct PlannerMenuBar: Scene {
    private let model: DayModel
    @AppStorage(MenuBarPresence.defaultsKey)
    private var presence = MenuBarPresence.always
    @AppStorage(PlannerAppDelegate.menuBarWombatKey)
    private var isWombat = false

    // The wombat settings of the Appearance pane, with its defaults: the item follows them at once. Not the
    // side it looks to: in the menu bar it looks right.
    @AppStorage(WombatStyle.defaultsKey)
    private var style = WombatStyle.pixel
    @AppStorage(WombatThought.defaultsKey)
    private var thought = WombatThought.earTwitch

    /// Whether the item is in the menu bar now. The system turns it off when the user drags the item out of
    /// the menu bar: then the pick is Never. It also reports the item gone when the pick took it away, which
    /// must not change the pick.
    private var isInserted: Binding<Bool> {
        Binding {
            presence.showsItem(hasDockIcon: MenuBarToday.shared.hasDockIcon)
        } set: { isShown in
            if !isShown {
                presence = presence.afterItemLeft(hasDockIcon: MenuBarToday.shared.hasDockIcon)
            }
        }
    }

    public var body: some Scene {
        MenuBarExtra(isInserted: isInserted) {
            MenuBarContent(model: model)
        } label: {
            if isWombat, let wombat = MenuBarWombat(style: style, thought: thought).icon {
                Image(nsImage: wombat)
                    .accessibilityLabel("Planner")
            } else {
                Label("Planner", systemImage: "calendar")
            }
        }
        // Never, picked while the app was in the menu bar only: back to the Dock, or nothing of it is left to see.
        // With the Dock icon there is nothing to do, and the Settings window the pick was made in stays in front.
        .onChange(of: presence) {
            if presence == .never, !MenuBarToday.shared.hasDockIcon {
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

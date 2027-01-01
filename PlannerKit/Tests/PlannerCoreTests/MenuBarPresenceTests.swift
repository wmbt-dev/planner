import Foundation
import PlannerCore
import Testing

@Test(arguments: [
    // The pick, the item with the Dock icon, the item without it, and whether Quit leaves the app running.
    (MenuBarPresence.always, true, true, true),
    (MenuBarPresence.inBackground, false, true, true),
    (MenuBarPresence.never, false, false, false),
])
internal func theItemShowsAndQuitStaysAsPicked(
    presence: MenuBarPresence,
    inDock: Bool,
    inBackground: Bool,
    staysAfterQuit: Bool
) {
    #expect(presence.showsItem(hasDockIcon: true) == inDock)
    #expect(presence.showsItem(hasDockIcon: false) == inBackground)
    #expect(presence.keepsRunningAfterQuit == staysAfterQuit)
    // The app is never left running with nothing to reach it by.
    #expect(!presence.keepsRunningAfterQuit || presence.showsItem(hasDockIcon: false))
}

@Test
internal func thePickIsAlwaysUntilOneIsStored() throws {
    let name = "MenuBarPresenceTests"
    let defaults = try #require(UserDefaults(suiteName: name))
    defer { defaults.removePersistentDomain(forName: name) }

    #expect(MenuBarPresence(in: defaults) == .always)
    defaults.set("unknown", forKey: MenuBarPresence.defaultsKey)
    #expect(MenuBarPresence(in: defaults) == .always)
    defaults.set(MenuBarPresence.never.rawValue, forKey: MenuBarPresence.defaultsKey)
    #expect(MenuBarPresence(in: defaults) == .never)
}

@Test(arguments: [
    // The pick, whether the app has its Dock icon, and the pick once the system says the item is gone.
    // The item was there, so the user dragged it out.
    (MenuBarPresence.always, true, MenuBarPresence.never),
    (MenuBarPresence.always, false, MenuBarPresence.never),
    (MenuBarPresence.inBackground, false, MenuBarPresence.never),
    // The pick took the item away itself: In the Background with the app in the Dock.
    (MenuBarPresence.inBackground, true, MenuBarPresence.inBackground),
    (MenuBarPresence.never, true, MenuBarPresence.never),
    (MenuBarPresence.never, false, MenuBarPresence.never),
])
internal func onlyAnItemTheUserTookOutTurnsThePickToNever(
    presence: MenuBarPresence,
    hasDockIcon: Bool,
    after: MenuBarPresence
) {
    #expect(presence.afterItemLeft(hasDockIcon: hasDockIcon) == after)
}

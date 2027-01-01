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

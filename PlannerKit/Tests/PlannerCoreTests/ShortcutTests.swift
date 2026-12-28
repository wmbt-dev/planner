import Foundation
import PlannerCore
import Testing

@Test
internal func defaultShortcutsDoNotCollide() {
    let map = ShortcutMap()

    for command in ShortcutCommand.allCases {
        #expect(map.conflicts(with: command).isEmpty)
        #expect(!Shortcut.system.contains(map[command]))
        #expect(map[command].isRecordable)
    }
}

@Test
internal func sharedShortcutIsAConflictForBothCommands() {
    var map = ShortcutMap()
    map[.today] = Shortcut("F")

    #expect(map.conflicts(with: .today) == [.search])
    #expect(map.conflicts(with: .search) == [.today])
    #expect(map.conflicts(with: .newEvent).isEmpty)
}

@Test
internal func changesSurviveARelaunchAndTheDefaultRemovesThem() {
    var map = ShortcutMap()
    map[.nextDay] = Shortcut("\u{F703}", [.command, .option])

    var restored = ShortcutMap(data: map.data)
    #expect(restored == map)
    #expect(restored[.nextDay].label == "⌥⌘→")
    #expect(restored[.previousDay] == Shortcut("["))

    restored[.nextDay] = Shortcut("]")
    #expect(restored == ShortcutMap())
}

@Test
internal func unreadableDataGivesTheDefaults() {
    #expect(ShortcutMap(data: Data()) == ShortcutMap())
    #expect(ShortcutMap(data: Data("{\"overrides\":{\"gone\":1}}".utf8)) == ShortcutMap())
}

@Test(arguments: [
    (Shortcut("F"), "⌘F", true),
    (Shortcut("n", [.command, .shift]), "⇧⌘N", true),
    (Shortcut("/", [.control, .option, .shift, .command]), "⌃⌥⇧⌘/", true),
    (Shortcut(" ", .control), "⌃Space", true),
    // Would fire while typing.
    (Shortcut("a", []), "A", false),
    (Shortcut("a", [.option, .shift]), "⌥⇧A", false),
    (Shortcut("", .command), "⌘", false),
])
internal func shortcutLabelAndWhetherItCanBeRecorded(shortcut: Shortcut, label: String, isRecordable: Bool) {
    #expect(shortcut.label == label)
    #expect(shortcut.isRecordable == isRecordable)
}

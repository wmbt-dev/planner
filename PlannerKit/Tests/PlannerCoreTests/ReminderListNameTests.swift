import PlannerCore
import Testing

@Test(arguments: [
    ("🏠 Home", "🏠", "Home"),
    ("🏠Home", "🏠", "Home"),
    // A family and a flag are one character each.
    ("👨‍👩‍👧 Family", "👨‍👩‍👧", "Family"),
    ("🇵🇱 Poland", "🇵🇱", "Poland"),
    ("Home", nil, "Home"),
    ("Home 🏠", nil, "Home 🏠"),
    // Not emoji: a digit, a letter with an accent, another script.
    ("2026 plans", nil, "2026 plans"),
    ("Études", nil, "Études"),
    ("Список", nil, "Список"),
    // Only an emoji: that is its name.
    ("🏠", nil, "🏠"),
    ("", nil, ""),
])
internal func aLeadingEmojiIsTheSymbolOfTheList(name: String, emoji: String?, title: String) {
    let parts = ReminderListName.parts(of: name)

    #expect(parts.emoji == emoji)
    #expect(parts.title == title)
}

@Test(arguments: [
    ("Home", "🏠", "🏠 Home"),
    ("Home", "house", "Home"),
    ("Home", nil, "Home"),
])
internal func anEmojiSymbolGoesInFrontOfTheName(title: String, symbol: String?, expected: String) {
    #expect(ReminderListName.name(title: title, symbol: symbol) == expected)
}

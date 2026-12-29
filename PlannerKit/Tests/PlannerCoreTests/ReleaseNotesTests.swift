import PlannerCore
import Testing

private let changelog = """
    # Changelog

    An introduction, which is not a note.
    - Nor is an item before the first release.

    ## Unreleased

    - An item without a group is dropped.

    ### New

    - Links to entries
    -   Spaces around a line are trimmed \u{20}

    ### Fixed

    ## 1.1

    ### Fixed

    - A short trip is drawn
    Text that is not an item.

    ## 1.0
    """

@Test
internal func readsReleasesGroupsAndLines() {
    let releases = ReleaseNotes(markdown: changelog).releases

    // "Fixed" under Unreleased and the whole of 1.0 have no lines, so they are left out.
    #expect(releases.map(\.title) == ["Unreleased", "1.1"])
    #expect(releases.first?.groups.map(\.title) == ["New"])
    #expect(releases.first?.groups.first?.lines == ["Links to entries", "Spaces around a line are trimmed"])
    #expect(releases.last?.groups.map(\.title) == ["Fixed"])
    #expect(releases.last?.groups.first?.lines == ["A short trip is drawn"])
}

@Test
internal func readsNothingFromTextWithoutNotes() {
    #expect(ReleaseNotes(markdown: "").releases.isEmpty)
    #expect(ReleaseNotes(markdown: "# Changelog\n\n## Unreleased\n\n### New\n").releases.isEmpty)
}

@Test(arguments: [
    // A first install has seen no version.
    (nil, "1.0", false),
    ("1.0", "1.0", false),
    ("1.0", "1.1", true),
    // A version put back is a change too.
    ("1.1", "1.0", true),
])
internal func showsOnceAfterTheVersionChanges(seen: String?, running: String, shows: Bool) {
    #expect(ReleaseNotes.showsAfterUpdate(seen: seen, running: running) == shows)
}

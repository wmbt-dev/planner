# wmbt-planner

Native daily planner for macOS, iPhone and iPad, built on the system calendar accounts (EventKit). Personal project, pre-MVP.

## Where things are

- `Planner/`: Xcode app project (`Planner.xcodeproj`, scheme `Planner`). A thin shell: it only hosts views from `PlannerUI`.
- `Planner/PlannerWidgets/`: the widget extension target (iOS only), as thin as the app: it only hosts `PlannerWidget` from `PlannerWidgets`.
- `PlannerKit/`: local Swift package, where all real code goes.
  - `PlannerCore`: pure logic and value types. Foundation only. Table-tested with Swift Testing.
  - `CalendarStore`: the only code that imports EventKit. One actor around `EKEventStore`; only Sendable snapshots leave it.
  - `AIClient`: the only code that talks to a language model (the Claude API over `URLSession`) and the Keychain entry for the user's key. Depends on nothing; `PlannerCore` builds the prompt and reads the answer.
  - `WeatherStore`: the only code that imports WeatherKit and CoreLocation. One actor; only Sendable `DayForecast` values leave it.
  - `MapStore`: the only code that searches the map and asks for directions (MapKit). One actor; only Sendable `MapPlace` values and travel times leave it. The device's location comes from `WeatherStore`.
  - `NotificationStore`: the only code that imports UserNotifications. Schedules what `PlannerCore` planned and reports taps; it never reads the calendar.
  - `AppUpdates`: the only code that imports Sparkle, the Mac updater. Sparkle is linked only into the build `scripts/package.sh` makes; see `docs/updates.md`.
  - `PlannerUI`: SwiftUI views.
  - `PlannerWidgets`: the WidgetKit widget, its timeline provider and views. Reads through `CalendarStore` and never writes, with one exception: the `CompleteReminder` App Intent ticks a reminder from the widget; what it shows and when it reloads is decided in `PlannerCore`.
- `research/`: feasibility, competitors and tech-stack reports. Not in the repository: the owner keeps them in the main checkout on their Mac, so a clone or a worktree has none. The architecture they settled is the layering described here.
- `design/timeline-mockups.html`: the agreed day-timeline concept.
- `CHANGELOG.md`: the release notes, written by hand. `PlannerUI` bundles it through a link (`PlannerKit/Sources/PlannerUI/CHANGELOG.md`); `Planner/ci_scripts/` reads it for TestFlight and the GitHub release.

## Decisions already made

- Pure Swift, Swift 6 language mode. No Rust core.
- Minimum iOS 27 and macOS 27. No availability checks for older systems.
- App-side state (hidden events, calendar sets) will sync through CloudKit, but not in the MVP.
- Use system components and let the system draw Liquid Glass; no custom chrome.

## Commands

Run from the repo root. Tools are pinned in `.tool-versions`; run `mise install` first.

```sh
(cd PlannerKit && swift test)                       # package tests
mise exec -- swiftlint lint --strict                # lint, must exit 0
xcodebuild build -project Planner/Planner.xcodeproj -scheme Planner \
  -destination platform=macOS CODE_SIGNING_ALLOWED=NO            # compile the Mac app
xcodebuild build -project Planner/Planner.xcodeproj -scheme Planner \
  -destination generic/platform=iOS CODE_SIGNING_ALLOWED=NO      # compile the iOS app
```

Command-line builds with signing off only prove the code compiles. Running the app, calendar permission prompts and anything involving real accounts or devices need the owner in Xcode; say so instead of claiming it works.

## Rules the linter enforces

SwiftLint runs with every rule on, as a pre-commit hook (`mise exec -- lefthook install` once per clone) and in CI. Write code that passes first time:

- Every declaration states its access level, including `internal`.
- Attributes such as `@Test` and `@MainActor` go on their own line above functions and types.
- Public declarations have a doc comment.
- Layering is an error to break: `PlannerCore` imports only Foundation; EventKit only in `CalendarStore`; WeatherKit and CoreLocation only in `WeatherStore`; MapKit only in `MapStore` (and `WeatherStore`, and the one map view `EventMap.swift`); UserNotifications only in `NotificationStore`; Sparkle only in `AppUpdates`; no SwiftUI, UIKit or AppKit below `PlannerUI`; the app target does not import SwiftData, CloudKit, `PlannerCore`, `CalendarStore`, `WeatherStore` or `MapStore`.
- Do not disable a rule to get past it. If a rule is wrong for the project, raise it with the owner.

## Working on an issue

1. Read the issue with `gh issue view <number>`. Open issues are the backlog: `gh issue list`. Work is tracked in the organisation's project "Planner"; a new issue goes on it (`gh issue create --project Planner`).
2. Branch from an up-to-date `main`, one branch per issue. Commit messages and pull request titles follow Conventional Commits (`type(scope): summary`); the commit-msg hook and CI both check it with cocogitto (`cog verify`).
3. Put logic in `PlannerCore` with tests. Keep EventKit behind `CalendarStore`.
4. A `feat` or a `fix` adds one line to `CHANGELOG.md` under `## Unreleased` (`### New` or `### Fixed`): what the user sees, in plain words, on one line. The app's "What's New" page, the TestFlight notes and the GitHub release are read from that file.
5. Before opening a pull request: package tests pass, lint exits 0, both builds above succeed.
6. Open a pull request that says what was verified and what was not, and closes the issue (`Closes #12` in its description; CI refuses a pull request that closes none). The owner merges.

Do not hand-edit `Planner.xcodeproj`. The project uses folder-synchronised groups, so new files under `Planner/Planner` are picked up automatically; target, capability and signing changes are made by the owner in Xcode.

Anything that needs real iCloud, Google and Exchange accounts on more than one device is for the owner: an agent can build the test harness, but the owner runs it and records the results in the issue.

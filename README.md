# wmbt-planner

A native daily planner for macOS, iPhone and iPad. It shows the calendars and reminders that are already on the
device (iCloud, Google, Exchange and whatever else is set up in the system) on one timeline. There is no account
to create and no server behind it.

**Status:** pre-release. The owner uses it daily through TestFlight; there is no public build and no App Store
listing yet. Expect rough edges and changes without notice.

## What it does today

- **Views:** agenda, day, 3 days, week, month and year, with a sidebar month and a command palette.
- **Events and reminders:** create, edit, delete, drag to move or resize, tick reminders. Changes are written
  to the system calendars and Reminders.
- **Reminders view:** Today, Upcoming and Anytime, by list, with headings.
- **Calendar sets:** named groups of calendars; a Focus can pick the set.
- **Duplicates and clutter:** the same event in several calendars is shown once; single events can be hidden.
- **Calls and places:** a join button for meeting links, a map for an event's location, travel time.
- **Mirroring:** rules that copy events from one calendar to another, on the device, while the app is open.
- **Invitations:** listed, and answered through the system's own event view (EventKit does not let other apps
  answer).
- **Around the day:** Apple Weather in the day headers, extra time zones, notifications with mutes, customisable
  keyboard shortcuts.
- **Widgets** (iPhone and iPad): Home Screen and Lock Screen.
- **Optional AI, with your own key:** type an event or reminder in plain words, and get a short summary of the
  day or week. Off until you add a Claude API key.
- **Updates:** a Mac build made for download outside the App Store updates itself with Sparkle
  ([docs/updates.md](docs/updates.md)).

## Platforms

macOS 27, iOS 27 and iPadOS 27 or later. Swift 6 language mode. Building needs Xcode 27.

## Build and run

Tools are pinned in `.tool-versions`; run `mise install` once. From the repository root:

```sh
(cd PlannerKit && swift test)                       # package tests
mise exec -- swiftlint lint --strict                # lint, must exit 0
xcodebuild build -project Planner/Planner.xcodeproj -scheme Planner \
  -destination platform=macOS CODE_SIGNING_ALLOWED=NO            # compile the Mac app
xcodebuild build -project Planner/Planner.xcodeproj -scheme Planner \
  -destination generic/platform=iOS CODE_SIGNING_ALLOWED=NO      # compile the iOS app
```

To run it, open `Planner/Planner.xcodeproj` in Xcode and run the `Planner` scheme. The project is signed with
the owner's team and bundle identifiers (`me.wmbt.Planner`): to run your own copy, pick your team and your own
identifiers in Signing & Capabilities. Weather needs the WeatherKit capability on your identifier, and iCloud
sync the iCloud one; the rest works without them.

**The app works on your real calendars and reminders.** A build run from Xcode is not a sandbox: an event
deleted there is deleted.

## Architecture

- `Planner/`: the Xcode app project and the widget extension. Thin shells that only host views.
- `PlannerKit/`: a local Swift package with all the real code and no outside dependencies.
  - `PlannerCore`: pure logic and value types, Foundation only, table-tested.
  - `CalendarStore`: the only code that imports EventKit. One actor; only Sendable snapshots leave it.
  - `AIClient`: the only code that talks to a language model, and the Keychain entry for the key.
  - `WeatherStore`: the only code that imports WeatherKit and CoreLocation.
  - `MapStore`: the only code that searches the map and asks for directions (MapKit).
  - `NotificationStore`: the only code that imports UserNotifications.
  - `PlannerUI`: the SwiftUI views.
  - `PlannerWidgets`: the WidgetKit widget. It reads through `CalendarStore`; its one write is the `CompleteReminder` App Intent, which ticks a reminder.

SwiftLint runs with every rule on, and custom rules in `.swiftlint.yml` make breaking this layering an error.

## Privacy

There is no server of ours, no account, no analytics and no tracking. What leaves the app, and where it goes:

- **Calendars and reminders** are read and written on the device through EventKit. They sync as they always
  did, through the accounts set up in the system.
- **AI** is off until you enter your own Claude API key. The key is stored in the Keychain (and carried by
  iCloud Keychain if you use it). Requests go from the device straight to `api.anthropic.com` with that key:
  the text you typed, or for a summary the titles, times and places of the entries in the days summarised.
- **Weather** comes from Apple's WeatherKit, for the device's location, which the app asks permission for.
- **Maps:** place search and travel times go to Apple through MapKit.
- **Settings** sync between your devices through the iCloud key-value store of your own iCloud account. That
  includes saved places and which events are hidden or muted.
- **Notifications** are local, scheduled on the device.

## More to read

- [docs/testflight.md](docs/testflight.md): how the owner's two TestFlight versions (Planner and Planner Dev)
  are built by Xcode Cloud. It is a record of one setup, not a guide you need to follow.
- [CHANGELOG.md](CHANGELOG.md): what changed, version by version; the app shows it as "What's New".
- [design/](design): mock-ups and icon concepts. The data in them is made up.
- [CLAUDE.md](CLAUDE.md): the working rules for coding agents; most of this code was written by them and
  reviewed by the owner.

## Contributing

See [CONTRIBUTING.md](CONTRIBUTING.md). To report a security problem, see [SECURITY.md](SECURITY.md).

## Licence

[GPL-3.0](LICENSE). Copyright © 2026 Evgeny Mahnovets.

The name, the icons and the wombat are not covered by the licence: do not ship a copy that wears them.

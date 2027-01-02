# Changelog

What changed in Planner, for the people who use it. The newest is on top; a pull request with a `feat` or a
`fix` adds its line under Unreleased ([CONTRIBUTING.md](CONTRIBUTING.md)). The app's "What's New" page, the
TestFlight notes and the GitHub releases are all read from this file, so a line is one line, in plain words.

## Unreleased

### New

- Reminder categories: a `#tag` on the last line of a reminder's notes is its category, edited under Tags in the details and shown on the reminder's row. A list can be grouped by category, and Sort into Categories… in the list's menu proposes one for each reminder without.
- Filter reminders by tag: click a tag on a reminder's row to see only the reminders of that list or page with it; click the tag again, or the pill on top of the list, to see all of them.
- Swipe a reminder in the Reminders view: right to complete it (or to mark it not completed), left to edit or delete it.
- Show Completed is remembered for each reminder list; Today, Upcoming and Anytime continue to share the existing setting.
- Rename a reminder in the Reminders view by clicking its title: Return or a click elsewhere saves, Escape cancels.
- The Mac app downloaded from GitHub or installed with Homebrew updates itself: Check for Updates… in the app menu, and an Updates tab in Settings.
- Planner stays current in the background: the Mac app keeps its notifications and Dock icon up to date with its window closed and can open at login (Settings, General); iPhone and iPad refresh notifications and widgets in the background, planned two months ahead.
- A menu bar item on the Mac with what is left of today and a Join button for the meeting that is on or next. Quit leaves Planner running in the menu bar, where it keeps notifications current; Quit Planner in its menu quits it. Show in Menu Bar in Settings, General picks Always, In the Background (only after Quit or a login) or Never (Quit then quits). Menu Bar Icon in Settings, Appearance makes the item your wombat.
- In the widget, a tap on a reminder's circle completes it without opening Planner, and a tap on an event opens its details.
- A reminder you complete shows its tick for a moment before it leaves, in the Reminders view with Show Completed off and in the widget; untick it in that moment in the Reminders view and it stays.

### Fixed

- On the Mac, a swipe in the agenda moves to the next or previous day again instead of snapping back.
- A link to one event of a repeating series that was moved more than a week from its planned day opens it while its new day is within a week of today.

## 1.0

### New

- A "What's New" page with these notes: shown once after an update, and under Settings, About.
- Copy Link in the menu of an event or a reminder; the link opens that entry in Planner.
- Link a reminder with an event by dragging it onto the event, on the Mac and iPad. The event's details list its linked reminders.
- An agenda card shows how many reminders are linked with its event; a click on the count opens the Reminders view narrowed to them.
- A reminder linked with an event gets the event's link in its notes, so Reminders can open the event in Planner.
- Copy a reminder list as Markdown from the list's menu: the open reminders, all of them, or all with their details.
- The first pre-release. Your calendars and reminders on one timeline: agenda, day, 3 days, week, month and year.
- Create, edit, move and delete events and reminders; changes go to the system calendars and Reminders.
- A Reminders view with Today, Upcoming and Anytime, by list.
- Calendar sets, which a Focus can pick; the same event in several calendars is shown once.
- Join buttons for calls, a map and travel time for places, weather, extra time zones and notifications.
- Rules that mirror events from one calendar to another, on the Mac.
- Widgets for the Home Screen and the Lock Screen on iPhone and iPad.
- With your own Claude API key: type an entry in plain words, and get a summary of the day or the week.

### Fixed

- A short trip to an event gets the smallest travel block on the timeline instead of none.

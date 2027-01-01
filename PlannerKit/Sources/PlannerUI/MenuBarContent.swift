#if os(macOS)
import PlannerCore
import SwiftUI

/// The menu of the menu bar item, see `PlannerMenuBar`.
internal struct MenuBarContent: View {
    internal let model: DayModel

    @Environment(\.openWindow)
    private var openWindow
    @Environment(\.openSettings)
    private var openSettings
    @Environment(\.openURL)
    private var openURL

    internal var body: some View {
        let day = MenuBarToday.shared.day(of: model)
        Section(Date.now.formatted(.dateTime.weekday(.wide).day().month(.wide))) {
            if day.rows.isEmpty {
                Text("Nothing Else for Today")
            }
            ForEach(day.rows) { entry in
                Button(Self.title(of: entry)) { openPlanner() }
            }
            if day.moreCount > 0 {
                Text("\(day.moreCount) more")
            }
        }
        if let join = day.join, let url = join.callURL {
            Divider()
            Button("Join \(join.title)", systemImage: "video") { openURL(url) }
        }
        Divider()
        Button("Open Planner") { openPlanner() }
        Button("Settings…") {
            openSettings()
            PlannerAppDelegate.comeToFront(settings: true)
        }
        Divider()
        Button("Quit Planner") { PlannerAppDelegate.quit() }
    }

    /// The start of a timed entry and its title; an all-day event or a reminder with no time has only a title.
    private static func title(of entry: TimelineEntry) -> String {
        guard let start = entry.interval?.start, !entry.isAllDay else {
            return entry.title
        }
        return "\(start.formatted(date: .omitted, time: .shortened))  \(entry.title)"
    }

    /// Brings the app back to the Dock on today, with a window.
    private func openPlanner() {
        model.show(.now)
        if !PlannerAppDelegate.showInDock() {
            // Opened before the app comes to the front, so on this desktop and not where its Settings window is.
            openWindow(id: PlannerCommands.windowID)
            PlannerAppDelegate.comeToFront(settings: false)
        }
    }
}
#endif

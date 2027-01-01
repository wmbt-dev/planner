//
//  PlannerApp.swift
//  Planner
//
//  Created by Evgeny Mahnovets on 24/12/2026.
//

import PlannerUI
import SwiftUI

@main
internal struct PlannerApp: App {
    private static let defaultWidth = 1_100.0
    private static let defaultHeight = 760.0

    #if os(macOS)
    /// Keeps the app in the menu bar after Quit, or quits it with the last window, as the user chose.
    @NSApplicationDelegateAdaptor(PlannerAppDelegate.self)
    private var appDelegate
    #endif
    /// One model for every window and the settings, so a changed calendar set shows at once.
    @State private var model = systemDayModel()

    internal var body: some Scene {
        RefreshedInBackground(model: model) {
            WindowGroup(id: PlannerCommands.windowID) {
                ContentView(model: model)
            }
            // Without it a window with no remembered frame opens at its smallest size.
            .defaultSize(width: Self.defaultWidth, height: Self.defaultHeight)
            .commands { PlannerCommands() }
        }
        #if os(macOS)
        Settings {
            SettingsView(model: model)
        }
        PlannerMenuBar(model: model)
        #endif
    }
}

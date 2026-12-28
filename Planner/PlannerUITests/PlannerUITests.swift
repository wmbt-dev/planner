//
//  PlannerUITests.swift
//  PlannerUITests
//
//  Created by Evgeny Mahnovets on 24/12/2026.
//

import Testing
import XCUIAutomation

@MainActor
internal struct PlannerUITests {
    private let app = XCUIApplication()

    internal init() {
        // UI tests must launch the application that they test.
        app.launch()
    }

    @Test
    internal func example() {
        // Use APIs like `#expect(...)` to check expected conditions.

        // XCUIAutomation Documentation
        // https://developer.apple.com/documentation/xcuiautomation

        // Swift Testing Documentation
        // https://developer.apple.com/documentation/testing
    }
}

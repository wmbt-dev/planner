//
//  ContentView.swift
//  Planner
//
//  Created by Evgeny Mahnovets on 24/12/2026.
//

import PlannerUI
import SwiftUI

internal struct ContentView: View {
    internal let model: DayModel

    internal var body: some View {
        PlannerRootView(model: model)
    }
}

#Preview {
    ContentView(model: DayModel())
}

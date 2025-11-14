//
//  LockedInApp.swift
//  LockedIn
//
//  Created by Vasco de Graaff on 11/14/25.
//

import SwiftUI

@main
struct LockedInApp: App {
    @State private var appState = AppState.shared

    var body: some Scene {
        // Main Window
        WindowGroup {
            ContentView()
                .environment(appState)
                .onAppear {
                    appState.onAppear()
                }
        }
        .commands {
            CommandGroup(replacing: .newItem) {}
        }

        // Menu Bar Extra (Phase 2)
        // MenuBarExtra("LockedIn", systemImage: "clock.fill") {
        //     MenuBarView()
        //         .environment(appState)
        // }
    }
}

//
//  ContentView.swift
//  LockedIn
//
//  Created by Vasco de Graaff on 11/14/25.
//

import SwiftUI

struct ContentView: View {
    @Environment(AppState.self) private var appState

    var body: some View {
        TabView(selection: Binding(
            get: { appState.selectedTab },
            set: { appState.selectedTab = $0 }
        )) {
            DashboardView()
                .tabItem {
                    Label("Dashboard", systemImage: "chart.bar.fill")
                }
                .tag(0)

            ActivityListView()
                .tabItem {
                    Label("Activities", systemImage: "list.bullet")
                }
                .tag(1)

            CalendarView()
                .tabItem {
                    Label("Calendar", systemImage: "calendar")
                }
                .tag(2)

            SettingsView()
                .tabItem {
                    Label("Settings", systemImage: "gear")
                }
                .tag(3)
        }
        .frame(minWidth: 800, minHeight: 600)
        .alert("Permissions Required", isPresented: Binding(
            get: { appState.showingPermissionAlert },
            set: { appState.showingPermissionAlert = $0 }
        )) {
            Button("Open Settings") {
                Permissions.shared.openSystemPreferences()
            }
            Button("Later", role: .cancel) {}
        } message: {
            Text("""
            LockedIn needs Accessibility and Screen Recording permissions to track your activity.

            Your data stays completely private on your device.
            """)
        }
    }
}

#Preview {
    ContentView()
        .environment(AppState.shared)
}

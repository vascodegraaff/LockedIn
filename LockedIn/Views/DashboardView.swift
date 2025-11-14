//
//  DashboardView.swift
//  LockedIn
//
//  Created by Vasco de Graaff on 11/14/25.
//

import SwiftUI

struct DashboardView: View {
    @Environment(AppState.self) private var appState
    @State private var refreshTimer: Timer?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                // Header
                headerSection

                // Timeline
                timelineSection

                // Current Activity (Live)
                if appState.isTracking {
                    currentActivitySection
                }

                // Stats Cards
                statsSection

                // Category Breakdown
                categorySection

                HStack(spacing: 16) {
                    // Top Apps
                    topAppsSection

                    // Top Websites
                    topWebsitesSection
                }

                // Recent Activities
                recentActivitiesSection
            }
            .padding()
        }
        .navigationTitle("Dashboard")
        .onAppear {
            // Initial refresh
            Task {
                await appState.refreshData()
            }

            // Start live updates every 2 seconds
            refreshTimer = Timer.scheduledTimer(withTimeInterval: 2.0, repeats: true) { _ in
                Task {
                    await appState.refreshData()
                }
            }
        }
        .onDisappear {
            // Stop timer when view disappears
            refreshTimer?.invalidate()
            refreshTimer = nil
        }
    }

    // MARK: - Header Section

    private var headerSection: some View {
        HStack {
            VStack(alignment: .leading) {
                Text("Today's Activity")
                    .font(.title)
                    .fontWeight(.bold)

                Text(Date().formatted(date: .long, time: .omitted))
                    .foregroundStyle(.secondary)
            }

            Spacer()

            // Tracking Toggle
            Button(action: {
                appState.toggleTracking()
            }) {
                HStack {
                    Image(systemName: appState.isTracking ? "pause.circle.fill" : "play.circle.fill")
                    Text(appState.isTracking ? "Tracking" : "Paused")
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
                .background(appState.isTracking ? Color.green : Color.gray)
                .foregroundColor(.white)
                .cornerRadius(20)
            }
            .buttonStyle(.plain)
        }
    }

    // MARK: - Timeline Section

    private var timelineSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Timeline")
                .font(.headline)

            DashboardTimelineView(activities: appState.recentActivities)
                .frame(height: 80)
        }
        .padding()
        .background(Color(nsColor: .controlBackgroundColor))
        .cornerRadius(12)
    }

    // MARK: - Current Activity Section

    private var currentActivitySection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Circle()
                    .fill(Color.green)
                    .frame(width: 8, height: 8)

                Text("Currently Tracking")
                    .font(.headline)
                    .foregroundStyle(.secondary)
            }

            if let activity = ActivityMonitor.shared.currentActivity {
                HStack(spacing: 16) {
                    // App icon placeholder
                    Circle()
                        .fill(Category.byName(activity.category).swiftUIColor)
                        .frame(width: 48, height: 48)
                        .overlay {
                            Image(systemName: "app.fill")
                                .foregroundColor(.white)
                        }

                    VStack(alignment: .leading, spacing: 4) {
                        Text(activity.appName)
                            .font(.title3)
                            .fontWeight(.semibold)

                        if let windowTitle = activity.windowTitle, !windowTitle.isEmpty, windowTitle != "***" {
                            Text(windowTitle)
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                                .lineLimit(1)
                        }

                        HStack(spacing: 8) {
                            Label(activity.category, systemImage: "tag.fill")
                                .font(.caption)
                                .foregroundStyle(.secondary)

                            Text("•")
                                .foregroundStyle(.secondary)

                            Text(activity.formattedDuration)
                                .font(.caption)
                                .foregroundStyle(.green)
                                .fontWeight(.medium)
                        }
                    }

                    Spacer()
                }
                .padding()
                .background(Color(nsColor: .controlBackgroundColor).opacity(0.5))
                .cornerRadius(12)
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(Category.byName(activity.category).swiftUIColor.opacity(0.3), lineWidth: 1)
                )
            } else {
                Text("Waiting for activity...")
                    .foregroundStyle(.secondary)
                    .padding()
            }
        }
        .padding()
        .background(Color(nsColor: .controlBackgroundColor))
        .cornerRadius(12)
    }

    // MARK: - Stats Section

    private var statsSection: some View {
        HStack(spacing: 16) {
            StatCard(
                title: "Total Time",
                value: appState.todayTotalTime,
                icon: "clock.fill",
                color: .blue
            )

            StatCard(
                title: "Productive Time",
                value: appState.todayProductiveTime,
                icon: "checkmark.circle.fill",
                color: .green
            )

            StatCard(
                title: "Focus Score",
                value: appState.formatPercentage(appState.todayFocusScore),
                icon: "target",
                color: .purple
            )
        }
    }

    // MARK: - Category Section

    private var categorySection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Time by Category")
                .font(.headline)

            if let stats = appState.todayStats, !stats.categoriesBreakdown.isEmpty {
                VStack(spacing: 8) {
                    ForEach(stats.topCategories, id: \.category) { item in
                        CategoryRow(
                            category: item.category,
                            duration: item.seconds,
                            total: stats.totalSeconds
                        )
                    }
                }
            } else {
                Text("No activity data yet today")
                    .foregroundStyle(.secondary)
                    .padding()
            }
        }
        .padding()
        .background(Color(nsColor: .controlBackgroundColor))
        .cornerRadius(12)
    }

    // MARK: - Top Apps Section

    private var topAppsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Apps")
                .font(.headline)

            if !appState.topAppsToday.isEmpty {
                VStack(spacing: 8) {
                    ForEach(Array(appState.topAppsToday.prefix(10).enumerated()), id: \.offset) { index, item in
                        AppRow(
                            rank: index + 1,
                            appName: item.app,
                            duration: item.duration
                        )
                    }
                }
            } else {
                Text("No app usage data yet today")
                    .foregroundStyle(.secondary)
                    .padding()
            }
        }
        .padding()
        .frame(maxWidth: .infinity)
        .background(Color(nsColor: .controlBackgroundColor))
        .cornerRadius(12)
    }

    // MARK: - Top Websites Section

    private var topWebsitesSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Websites")
                .font(.headline)

            if !appState.topWebsitesToday.isEmpty {
                VStack(spacing: 8) {
                    ForEach(Array(appState.topWebsitesToday.prefix(10).enumerated()), id: \.offset) { index, item in
                        WebsiteRow(
                            rank: index + 1,
                            url: item.url,
                            duration: item.duration
                        )
                    }
                }
            } else {
                Text("No website data yet today")
                    .foregroundStyle(.secondary)
                    .padding()
            }
        }
        .padding()
        .frame(maxWidth: .infinity)
        .background(Color(nsColor: .controlBackgroundColor))
        .cornerRadius(12)
    }

    // MARK: - Recent Activities Section

    private var recentActivitiesSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Recent Activities")
                .font(.headline)

            if !appState.recentActivities.isEmpty {
                VStack(spacing: 4) {
                    ForEach(appState.recentActivities.prefix(10)) { activity in
                        ActivityRowCompact(activity: activity)
                    }
                }
            } else {
                Text("No recent activities")
                    .foregroundStyle(.secondary)
                    .padding()
            }
        }
        .padding()
        .background(Color(nsColor: .controlBackgroundColor))
        .cornerRadius(12)
    }
}

// MARK: - Supporting Views

struct StatCard: View {
    let title: String
    let value: String
    let icon: String
    let color: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: icon)
                    .foregroundColor(color)
                Spacer()
            }

            Text(value)
                .font(.title)
                .fontWeight(.bold)

            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(nsColor: .controlBackgroundColor))
        .cornerRadius(12)
    }
}

struct CategoryRow: View {
    let category: String
    let duration: Int
    let total: Int

    private var percentage: Double {
        guard total > 0 else { return 0 }
        return Double(duration) / Double(total)
    }

    private var formattedDuration: String {
        let hours = duration / 3600
        let minutes = (duration % 3600) / 60
        if hours > 0 {
            return "\(hours)h \(minutes)m"
        } else {
            return "\(minutes)m"
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Circle()
                    .fill(Category.byName(category).swiftUIColor)
                    .frame(width: 8, height: 8)

                Text(category)
                    .font(.subheadline)

                Spacer()

                Text(formattedDuration)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    Rectangle()
                        .fill(Color.gray.opacity(0.2))

                    Rectangle()
                        .fill(Category.byName(category).swiftUIColor)
                        .frame(width: geometry.size.width * percentage)
                }
            }
            .frame(height: 4)
            .cornerRadius(2)
        }
    }
}

struct AppRow: View {
    let rank: Int
    let appName: String
    let duration: Int

    private var formattedDuration: String {
        let hours = duration / 3600
        let minutes = (duration % 3600) / 60
        if hours > 0 {
            return "\(hours)h \(minutes)m"
        } else {
            return "\(minutes)m"
        }
    }

    var body: some View {
        HStack {
            Text("#\(rank)")
                .font(.caption)
                .foregroundStyle(.secondary)
                .frame(width: 30)

            Text(appName)
                .font(.subheadline)

            Spacer()

            Text(formattedDuration)
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .padding(.vertical, 4)
    }
}

struct ActivityRowCompact: View {
    let activity: Activity

    var body: some View {
        HStack {
            Circle()
                .fill(Category.byName(activity.category).swiftUIColor)
                .frame(width: 6, height: 6)

            VStack(alignment: .leading, spacing: 2) {
                Text(activity.appName)
                    .font(.subheadline)
                    .lineLimit(1)

                if let windowTitle = activity.windowTitle, !windowTitle.isEmpty {
                    Text(windowTitle)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            }

            Spacer()

            Text(activity.formattedDuration)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding(.vertical, 4)
    }
}

struct WebsiteRow: View {
    let rank: Int
    let url: String
    let duration: Int

    private var formattedDuration: String {
        let hours = duration / 3600
        let minutes = (duration % 3600) / 60
        if hours > 0 {
            return "\(hours)h \(minutes)m"
        } else {
            return "\(minutes)m"
        }
    }

    private var cleanURL: String {
        url.replacingOccurrences(of: "https://", with: "")
            .replacingOccurrences(of: "http://", with: "")
            .replacingOccurrences(of: "www.", with: "")
            .components(separatedBy: "/").first ?? url
    }

    var body: some View {
        HStack {
            Text("#\(rank)")
                .font(.caption)
                .foregroundStyle(.secondary)
                .frame(width: 30)

            Text(cleanURL)
                .font(.subheadline)
                .lineLimit(1)

            Spacer()

            Text(formattedDuration)
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .padding(.vertical, 4)
    }
}

struct DashboardTimelineView: View {
    let activities: [Activity]

    private var hourlyBlocks: [(hour: Int, activities: [Activity])] {
        var blocks: [Int: [Activity]] = [:]

        for activity in activities {
            let hour = Calendar.current.component(.hour, from: activity.startTime)
            blocks[hour, default: []].append(activity)
        }

        return blocks.sorted(by: { $0.key < $1.key }).map { (hour: $0.key, activities: $0.value) }
    }

    var body: some View {
        GeometryReader { geometry in
            ZStack(alignment: .leading) {
                // Background grid
                HStack(spacing: 0) {
                    ForEach(0..<24, id: \.self) { hour in
                        Rectangle()
                            .fill(Color.gray.opacity(0.1))
                            .frame(width: geometry.size.width / 24)
                            .overlay(
                                Rectangle()
                                    .strokeBorder(Color.gray.opacity(0.2), lineWidth: 0.5)
                            )
                    }
                }

                // Activity blocks
                ForEach(activities) { activity in
                    if let category = Category.all.first(where: { $0.name == activity.category }) {
                        let hour = Calendar.current.component(.hour, from: activity.startTime)
                        let minute = Calendar.current.component(.minute, from: activity.startTime)

                        let startOffset = (Double(hour) + Double(minute) / 60.0) / 24.0
                        let duration = activity.duration / 3600.0
                        let width = max((duration / 24.0) * geometry.size.width, 2)

                        Rectangle()
                            .fill(category.swiftUIColor)
                            .frame(width: width, height: 40)
                            .offset(x: startOffset * geometry.size.width)
                    }
                }
            }
        }
    }
}

#Preview {
    DashboardView()
        .environment(AppState.shared)
        .frame(width: 800, height: 600)
}

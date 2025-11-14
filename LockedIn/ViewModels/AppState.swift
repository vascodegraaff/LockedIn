//
//  AppState.swift
//  LockedIn
//
//  Created by Vasco de Graaff on 11/14/25.
//

import Foundation
import SwiftUI

@Observable
@MainActor
class AppState {
    // Singleton
    static let shared = AppState()

    // Services
    private let monitor = ActivityMonitor.shared
    private let database = DatabaseService.shared
    private let preferences = UserPreferences.shared
    private let permissions = Permissions.shared

    // Current state
    var currentActivity: Activity?
    var todayStats: DailyStats?
    var recentActivities: [Activity] = []
    var isTracking: Bool = false
    var hasPermissions: Bool = false

    // UI State
    var showingPermissionAlert: Bool = false
    var selectedTab: Int = 0

    private var refreshTimer: Timer?

    private init() {
        checkPermissions()
        setupRefreshTimer()
    }

    // MARK: - Setup

    private func setupRefreshTimer() {
        // Refresh stats every minute
        refreshTimer = Timer.scheduledTimer(withTimeInterval: 60.0, repeats: true) { [weak self] _ in
            Task { @MainActor in
                await self?.refreshData()
            }
        }
    }

    // MARK: - Permissions

    func checkPermissions() {
        hasPermissions = permissions.hasAllPermissions()

        if !hasPermissions {
            showingPermissionAlert = true
        }
    }

    func requestPermissions() {
        permissions.requestAllPermissions()

        // Check again after a delay
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) { [weak self] in
            self?.checkPermissions()
        }
    }

    // MARK: - Tracking Control

    func startTracking() {
        guard hasPermissions else {
            showingPermissionAlert = true
            return
        }

        monitor.startMonitoring()
        isTracking = true
        preferences.isTrackingEnabled = true

        Task {
            await refreshData()
        }
    }

    func stopTracking() {
        monitor.stopMonitoring()
        isTracking = false
        preferences.isTrackingEnabled = false
    }

    func toggleTracking() {
        if isTracking {
            stopTracking()
        } else {
            startTracking()
        }
    }

    // MARK: - Data Refresh

    func refreshData() async {
        do {
            // Refresh today's stats
            todayStats = try database.getTodayStats()

            // Refresh recent activities
            recentActivities = try database.getActivities(limit: Constants.UI.recentActivitiesCount)

            // Update current activity from monitor
            currentActivity = monitor.currentActivity

        } catch {
            print("❌ Failed to refresh data: \(error)")
        }
    }

    func refreshTodayStats() async {
        do {
            todayStats = try database.getTodayStats()
        } catch {
            print("❌ Failed to refresh today's stats: \(error)")
        }
    }

    // MARK: - Activity Management

    func recategorizeActivity(_ activity: Activity, to newCategory: String) async {
        guard let activityId = activity.id else { return }

        do {
            let updatedActivity = activity.withCategory(newCategory)
            try database.updateActivity(updatedActivity)

            // Refresh data
            await refreshData()

            print("✅ Activity recategorized to: \(newCategory)")
        } catch {
            print("❌ Failed to recategorize activity: \(error)")
        }
    }

    func deleteActivity(_ activity: Activity) async {
        guard let activityId = activity.id else { return }

        do {
            try database.deleteActivity(activityId)

            // Refresh data
            await refreshData()

            print("✅ Activity deleted")
        } catch {
            print("❌ Failed to delete activity: \(error)")
        }
    }

    // MARK: - Computed Properties

    var todayTotalTime: String {
        var totalSeconds = todayStats?.totalSeconds ?? 0

        // Add current activity duration if it's running
        if let current = monitor.currentActivity, current.isActive {
            totalSeconds += Int(current.duration)
        }

        return formatDuration(totalSeconds)
    }

    var todayProductiveTime: String {
        var productiveSeconds = todayStats?.productiveSeconds ?? 0

        // Add current activity duration if it's productive and running
        if let current = monitor.currentActivity, current.isActive, current.isProductive {
            productiveSeconds += Int(current.duration)
        }

        return formatDuration(productiveSeconds)
    }

    var todayFocusScore: Double {
        var totalSeconds = todayStats?.totalSeconds ?? 0
        var productiveSeconds = todayStats?.productiveSeconds ?? 0

        // Add current activity to the calculation
        if let current = monitor.currentActivity, current.isActive {
            totalSeconds += Int(current.duration)
            if current.isProductive {
                productiveSeconds += Int(current.duration)
            }
        }

        guard totalSeconds > 0 else { return 0.0 }
        return Double(productiveSeconds) / Double(totalSeconds)
    }

    var topAppsToday: [(app: String, duration: Int)] {
        // Get app usage from activities
        var appUsage: [String: Int] = [:]
        for activity in recentActivities {
            if Calendar.current.isDateInToday(activity.startTime) {
                appUsage[activity.appName, default: 0] += Int(activity.duration)
            }
        }

        // Add current running activity
        if let current = monitor.currentActivity, current.isActive {
            appUsage[current.appName, default: 0] += Int(current.duration)
        }

        return appUsage
            .sorted { $0.value > $1.value }
            .prefix(Constants.UI.topAppsCount)
            .map { (app: $0.key, duration: $0.value) }
    }

    var topWebsitesToday: [(url: String, duration: Int)] {
        // Get website usage from activities
        var websiteUsage: [String: Int] = [:]
        for activity in recentActivities {
            if Calendar.current.isDateInToday(activity.startTime),
               let url = activity.url, !url.isEmpty {
                websiteUsage[url, default: 0] += Int(activity.duration)
            }
        }

        // Add current running activity if it has a URL
        if let current = monitor.currentActivity, current.isActive,
           let url = current.url, !url.isEmpty {
            websiteUsage[url, default: 0] += Int(current.duration)
        }

        return websiteUsage
            .sorted { $0.value > $1.value }
            .prefix(Constants.UI.topAppsCount)
            .map { (url: $0.key, duration: $0.value) }
    }

    var topCategoriesToday: [(category: String, duration: Int)] {
        // Get category usage from activities
        var categoryUsage: [String: Int] = [:]
        for activity in recentActivities {
            if Calendar.current.isDateInToday(activity.startTime) {
                categoryUsage[activity.category, default: 0] += Int(activity.duration)
            }
        }

        // Add current running activity
        if let current = monitor.currentActivity, current.isActive {
            categoryUsage[current.category, default: 0] += Int(current.duration)
        }

        return categoryUsage
            .sorted { $0.value > $1.value }
            .map { (category: $0.key, duration: $0.value) }
    }

    // MARK: - Lifecycle

    func onAppear() {
        Task {
            await refreshData()
        }

        // Auto-start tracking if enabled
        if preferences.isTrackingEnabled && hasPermissions {
            startTracking()
        }
    }

    func onDisappear() {
        // Clean up if needed
    }
}

// MARK: - Formatting Helpers
extension AppState {
    func formatDuration(_ seconds: Int) -> String {
        let hours = seconds / 3600
        let minutes = (seconds % 3600) / 60

        if hours > 0 {
            return String(format: "%dh %dm", hours, minutes)
        } else if minutes > 0 {
            return String(format: "%dm", minutes)
        } else {
            return String(format: "%ds", seconds)
        }
    }

    func formatPercentage(_ value: Double) -> String {
        return String(format: "%.0f%%", value * 100)
    }
}

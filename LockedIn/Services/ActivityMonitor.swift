//
//  ActivityMonitor.swift
//  LockedIn
//
//  Created by Vasco de Graaff on 11/14/25.
//

import Foundation
import AppKit
import ApplicationServices

@Observable
class ActivityMonitor {
    static let shared = ActivityMonitor()

    // Current state
    var currentAppName: String = ""
    var currentWindowTitle: String = ""
    var currentURL: String?
    var isTracking: Bool = false
    var isIdle: Bool = false
    var currentActivity: Activity?

    // Private state
    private var monitoringTimer: Timer?
    private var idleTimer: Timer?
    private var debounceTimer: Timer?
    private var lastActivityTime: Date = Date()
    private var pendingActivities: [Activity] = []

    private let database = DatabaseService.shared
    private let preferences = UserPreferences.shared
    private let categorizer = ActivityCategorizer.shared

    private init() {}

    // MARK: - Monitoring Control

    func startMonitoring() {
        guard !isTracking else { return }

        isTracking = true
        print("🚀 Starting activity monitoring...")

        // Listen for app activation changes
        NSWorkspace.shared.notificationCenter.addObserver(
            self,
            selector: #selector(activeApplicationDidChange),
            name: NSWorkspace.didActivateApplicationNotification,
            object: nil
        )

        // Start polling timer for window title changes
        monitoringTimer = Timer.scheduledTimer(
            withTimeInterval: preferences.pollingInterval,
            repeats: true
        ) { [weak self] _ in
            self?.pollActiveWindow()
        }

        // Start idle detection timer
        startIdleDetection()

        // Initialize with current app
        updateCurrentApplication()
    }

    func stopMonitoring() {
        guard isTracking else { return }

        isTracking = false
        print("⏸️ Stopping activity monitoring...")

        // Clean up timers
        monitoringTimer?.invalidate()
        monitoringTimer = nil

        idleTimer?.invalidate()
        idleTimer = nil

        debounceTimer?.invalidate()
        debounceTimer = nil

        // Save current activity
        endCurrentActivity()

        // Remove observers
        NSWorkspace.shared.notificationCenter.removeObserver(self)
    }

    // MARK: - Application Change Detection

    @objc private func activeApplicationDidChange(_ notification: Notification) {
        updateCurrentApplication()
    }

    private func updateCurrentApplication() {
        guard let frontmostApp = NSWorkspace.shared.frontmostApplication else { return }

        let newAppName = frontmostApp.localizedName ?? "Unknown"
        let newWindowTitle = getActiveWindowTitle() ?? ""
        let newURL = extractURL(from: newWindowTitle, appName: newAppName)

        // Check if app is excluded
        if preferences.isAppExcluded(newAppName) {
            print("🚫 Skipping excluded app: \(newAppName)")
            endCurrentActivity()
            return
        }

        // Debug URL extraction
        if let url = newURL {
            print("🌐 Captured URL: \(url) from \(newAppName)")
        }

        // Check if anything changed
        if newAppName != currentAppName || newWindowTitle != currentWindowTitle || newURL != currentURL {
            currentAppName = newAppName
            currentWindowTitle = newWindowTitle
            currentURL = newURL

            scheduleActivityLogging()
        }
    }

    private func pollActiveWindow() {
        guard isTracking && !isIdle else { return }
        updateCurrentApplication()
    }

    // MARK: - Window Title Detection

    private func getActiveWindowTitle() -> String? {
        // Using AppleScript to get window title (requires accessibility permissions)
        let script = """
        tell application "System Events"
            set frontApp to first application process whose frontmost is true
            set windowTitle to name of front window of frontApp
            return windowTitle
        end tell
        """

        var error: NSDictionary?
        if let scriptObject = NSAppleScript(source: script) {
            let output = scriptObject.executeAndReturnError(&error)
            if error == nil {
                return output.stringValue
            }
        }

        return nil
    }

    // MARK: - URL Extraction

    private func extractURL(from windowTitle: String, appName: String) -> String? {
        guard preferences.shouldTrackURLs else { return nil }

        // Try to extract URL from address bar using Accessibility API
        if isBrowser(appName) {
            return extractURLFromAddressBar()
        }

        return nil
    }

    private func isBrowser(_ appName: String) -> Bool {
        // Get the frontmost application
        guard let app = NSWorkspace.shared.frontmostApplication,
              let bundleId = app.bundleIdentifier else {
            return false
        }

        // Check if the app can handle HTTP/HTTPS URLs (characteristic of browsers)
        if let httpURL = URL(string: "http://example.com"),
           let defaultBrowserURL = NSWorkspace.shared.urlForApplication(toOpen: httpURL),
           let defaultBrowserBundle = Bundle(url: defaultBrowserURL),
           defaultBrowserBundle.bundleIdentifier == bundleId {
            return true
        }

        // Also check if it's registered as a handler for http/https schemes
        if let appURL = NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleId),
           let bundle = Bundle(url: appURL),
           let urlTypes = bundle.object(forInfoDictionaryKey: "CFBundleURLTypes") as? [[String: Any]] {

            for urlType in urlTypes {
                if let schemes = urlType["CFBundleURLSchemes"] as? [String] {
                    if schemes.contains(where: { $0.lowercased() == "http" || $0.lowercased() == "https" }) {
                        return true
                    }
                }
            }
        }

        return false
    }

    private func extractURLFromAddressBar() -> String? {
        // Use Accessibility API to read the address bar
        guard let app = NSWorkspace.shared.frontmostApplication else {
            return nil
        }

        let appRef = AXUIElementCreateApplication(app.processIdentifier)
        var value: AnyObject?

        // Get the focused window
        if AXUIElementCopyAttributeValue(appRef, kAXFocusedWindowAttribute as CFString, &value) == .success {
            guard let window = value else { return nil }

            // Search for the address bar (URL field)
            // Different browsers use different accessibility labels
            let possibleRoles = [
                kAXTextFieldRole as String,
                "AXTextField"
            ]

            let possibleIdentifiers = [
                "address", "url", "location", "search",
                "Address and search bar", "Smart Search Field"
            ]

            if let urlField = findURLField(in: window as! AXUIElement, roles: possibleRoles, identifiers: possibleIdentifiers) {
                var urlValue: AnyObject?
                if AXUIElementCopyAttributeValue(urlField, kAXValueAttribute as CFString, &urlValue) == .success,
                   let url = urlValue as? String, !url.isEmpty {
                    return url
                }
            }
        }

        return nil
    }

    private func findURLField(in element: AXUIElement, roles: [String], identifiers: [String]) -> AXUIElement? {
        // Check if this element is the URL field
        var roleValue: AnyObject?
        if AXUIElementCopyAttributeValue(element, kAXRoleAttribute as CFString, &roleValue) == .success,
           let role = roleValue as? String, roles.contains(role) {

            // Check if it has a description or identifier matching our patterns
            var descValue: AnyObject?
            var identifierValue: AnyObject?
            AXUIElementCopyAttributeValue(element, kAXDescriptionAttribute as CFString, &descValue)
            AXUIElementCopyAttributeValue(element, kAXIdentifierAttribute as CFString, &identifierValue)

            let desc = (descValue as? String ?? "").lowercased()
            let identifier = (identifierValue as? String ?? "").lowercased()

            if identifiers.contains(where: { desc.contains($0) || identifier.contains($0) }) {
                return element
            }
        }

        // Recursively search children
        var childrenValue: AnyObject?
        if AXUIElementCopyAttributeValue(element, kAXChildrenAttribute as CFString, &childrenValue) == .success,
           let children = childrenValue as? [AXUIElement] {

            for child in children {
                if let found = findURLField(in: child, roles: roles, identifiers: identifiers) {
                    return found
                }
            }
        }

        return nil
    }

    // MARK: - Activity Logging with Debounce

    private func scheduleActivityLogging() {
        // Cancel existing debounce timer
        debounceTimer?.invalidate()

        // End current activity if exists
        if currentActivity != nil {
            endCurrentActivity()
        }

        // Create new activity but don't save yet (debounce)
        let newActivity = Activity(
            appName: currentAppName,
            windowTitle: preferences.shouldBlurWindowTitles ? "***" : currentWindowTitle,
            url: preferences.shouldStripURLs ? nil : currentURL,
            category: categorizer.categorize(appName: currentAppName, windowTitle: currentWindowTitle),
            startTime: Date()
        )

        currentActivity = newActivity

        // Schedule debounced save
        debounceTimer = Timer.scheduledTimer(
            withTimeInterval: Constants.Tracking.debounceInterval,
            repeats: false
        ) { [weak self] _ in
            self?.saveCurrentActivity()
        }
    }

    private func saveCurrentActivity() {
        guard let activity = currentActivity else { return }

        // Don't save very short activities
        let duration = Date().timeIntervalSince(activity.startTime)
        guard duration >= Constants.Tracking.minimumActivityDuration else {
            print("⏭️ Skipping very short activity (\(duration)s)")
            return
        }

        do {
            let activityId = try database.insertActivity(activity)
            print("✅ Logged activity: \(activity.appName) (\(Int(duration))s) - ID: \(activityId)")

            // Update current activity with the ID
            currentActivity = Activity(
                id: activityId,
                appName: activity.appName,
                windowTitle: activity.windowTitle,
                url: activity.url,
                category: activity.category,
                startTime: activity.startTime,
                endTime: activity.endTime,
                durationSeconds: activity.durationSeconds,
                isProductive: activity.isProductive,
                notes: activity.notes,
                confidenceScore: activity.confidenceScore,
                createdAt: activity.createdAt
            )
        } catch {
            print("❌ Failed to save activity: \(error)")
        }
    }

    private func endCurrentActivity() {
        guard let activity = currentActivity else { return }

        let now = Date()
        let updatedActivity = activity.withEndTime(now)

        do {
            if activity.id != nil {
                // Update existing activity
                try database.updateActivity(updatedActivity)
                print("📝 Updated activity end time: \(activity.appName)")
            } else {
                // Insert new activity (if debounce timer didn't fire yet)
                let duration = now.timeIntervalSince(activity.startTime)
                if duration >= Constants.Tracking.minimumActivityDuration {
                    _ = try database.insertActivity(updatedActivity)
                    print("✅ Saved activity on end: \(activity.appName)")
                }
            }
        } catch {
            print("❌ Failed to end activity: \(error)")
        }

        currentActivity = nil
    }

    // MARK: - Idle Detection

    private func startIdleDetection() {
        idleTimer = Timer.scheduledTimer(
            withTimeInterval: 1.0,
            repeats: true
        ) { [weak self] _ in
            self?.checkForIdle()
        }
    }

    private func checkForIdle() {
        let idleTime = CGEventSource.secondsSinceLastEventType(.combinedSessionState, eventType: CGEventType(rawValue: ~0)!)

        if idleTime >= preferences.idleTimeout {
            if !isIdle {
                isIdle = true
                print("💤 User went idle")
                endCurrentActivity()
            }
        } else {
            if isIdle {
                isIdle = false
                print("⚡️ User became active")
                updateCurrentApplication()
            }
        }
    }

    // MARK: - Manual Control

    func pauseTracking() {
        guard isTracking else { return }
        endCurrentActivity()
        monitoringTimer?.invalidate()
        print("⏸️ Tracking paused")
    }

    func resumeTracking() {
        guard isTracking else { return }
        startMonitoring()
        print("▶️ Tracking resumed")
    }
}

//
//  UserPreferences.swift
//  LockedIn
//
//  Created by Vasco de Graaff on 11/14/25.
//

import Foundation

@Observable
class UserPreferences {
    // Tracking preferences
    var isTrackingEnabled: Bool {
        didSet { savePreference(Constants.PreferenceKeys.isTrackingEnabled, value: isTrackingEnabled) }
    }

    var idleTimeoutSeconds: Int {
        didSet { savePreference(Constants.PreferenceKeys.idleTimeoutSeconds, value: idleTimeoutSeconds) }
    }

    var pollingIntervalSeconds: Double {
        didSet { savePreference(Constants.PreferenceKeys.pollingIntervalSeconds, value: pollingIntervalSeconds) }
    }

    // Privacy preferences
    var shouldBlurWindowTitles: Bool {
        didSet { savePreference(Constants.PreferenceKeys.shouldBlurWindowTitles, value: shouldBlurWindowTitles) }
    }

    var shouldStripURLs: Bool {
        didSet { savePreference(Constants.PreferenceKeys.shouldStripURLs, value: shouldStripURLs) }
    }

    var shouldTrackURLs: Bool {
        didSet { savePreference(Constants.PreferenceKeys.shouldTrackURLs, value: shouldTrackURLs) }
    }

    // Display preferences
    var dateFormat: String {
        didSet { savePreference(Constants.PreferenceKeys.dateFormat, value: dateFormat) }
    }

    var use24HourTime: Bool {
        didSet { savePreference(Constants.PreferenceKeys.use24HourTime, value: use24HourTime) }
    }

    // Excluded apps
    var excludedApps: Set<String>

    // Singleton
    static let shared = UserPreferences()

    private init() {
        // Load from UserDefaults or use defaults
        self.isTrackingEnabled = UserDefaults.standard.object(forKey: Constants.PreferenceKeys.isTrackingEnabled) as? Bool ?? true
        self.idleTimeoutSeconds = UserDefaults.standard.object(forKey: Constants.PreferenceKeys.idleTimeoutSeconds) as? Int ?? Int(Constants.Tracking.idleTimeout)
        self.pollingIntervalSeconds = UserDefaults.standard.object(forKey: Constants.PreferenceKeys.pollingIntervalSeconds) as? Double ?? Constants.Tracking.pollingInterval

        self.shouldBlurWindowTitles = UserDefaults.standard.object(forKey: Constants.PreferenceKeys.shouldBlurWindowTitles) as? Bool ?? false
        self.shouldStripURLs = UserDefaults.standard.object(forKey: Constants.PreferenceKeys.shouldStripURLs) as? Bool ?? false
        self.shouldTrackURLs = UserDefaults.standard.object(forKey: Constants.PreferenceKeys.shouldTrackURLs) as? Bool ?? true

        self.dateFormat = UserDefaults.standard.string(forKey: Constants.PreferenceKeys.dateFormat) ?? "MMM d, yyyy"
        self.use24HourTime = UserDefaults.standard.object(forKey: Constants.PreferenceKeys.use24HourTime) as? Bool ?? false

        // Load excluded apps from UserDefaults
        if let excludedAppsArray = UserDefaults.standard.array(forKey: "excludedApps") as? [String] {
            self.excludedApps = Set(excludedAppsArray)
        } else {
            self.excludedApps = Set(Constants.ExcludedApps.defaultExclusions)
        }
    }

    // MARK: - Excluded Apps Management
    func addExcludedApp(_ appName: String) {
        excludedApps.insert(appName)
        saveExcludedApps()
    }

    func removeExcludedApp(_ appName: String) {
        excludedApps.remove(appName)
        saveExcludedApps()
    }

    func isAppExcluded(_ appName: String) -> Bool {
        excludedApps.contains(appName)
    }

    private func saveExcludedApps() {
        UserDefaults.standard.set(Array(excludedApps), forKey: "excludedApps")
    }

    // MARK: - Private Helpers
    private func savePreference<T>(_ key: String, value: T) {
        UserDefaults.standard.set(value, forKey: key)
    }

    // MARK: - Reset to Defaults
    func resetToDefaults() {
        isTrackingEnabled = true
        idleTimeoutSeconds = Int(Constants.Tracking.idleTimeout)
        pollingIntervalSeconds = Constants.Tracking.pollingInterval
        shouldBlurWindowTitles = false
        shouldStripURLs = false
        shouldTrackURLs = true
        dateFormat = "MMM d, yyyy"
        use24HourTime = false
        excludedApps = Set(Constants.ExcludedApps.defaultExclusions)
        saveExcludedApps()
    }

    // MARK: - Computed Properties
    var idleTimeout: TimeInterval {
        TimeInterval(idleTimeoutSeconds)
    }

    var pollingInterval: TimeInterval {
        pollingIntervalSeconds
    }
}

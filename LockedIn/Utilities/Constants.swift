//
//  Constants.swift
//  LockedIn
//
//  Created by Vasco de Graaff on 11/14/25.
//

import Foundation

enum Constants {
    // MARK: - Database
    enum Database {
        static let databaseName = "lockedIn.sqlite"
        static var databasePath: String {
            let paths = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)
            let appSupportURL = paths[0].appendingPathComponent("LockedIn", isDirectory: true)

            // Create directory if it doesn't exist
            try? FileManager.default.createDirectory(at: appSupportURL, withIntermediateDirectories: true)

            return appSupportURL.appendingPathComponent(databaseName).path
        }
    }

    // MARK: - Activity Tracking
    enum Tracking {
        static let pollingInterval: TimeInterval = 1.0 // Poll window every 1 second
        static let debounceInterval: TimeInterval = 5.0 // Wait 5 seconds before logging
        static let batchWriteInterval: TimeInterval = 10.0 // Batch writes every 10 seconds
        static let idleTimeout: TimeInterval = 300.0 // 5 minutes of inactivity = idle
        static let minimumActivityDuration: TimeInterval = 1.0 // Don't log activities < 1 second
    }

    // MARK: - Categories
    enum Categories {
        static let uncategorized = "Uncategorized"
        static let development = "Development"
        static let communication = "Communication"
        static let design = "Design"
        static let entertainment = "Entertainment"
        static let administrative = "Administrative"
        static let productivity = "Productivity"
        static let browsing = "Browsing"

        static let all = [
            development,
            communication,
            design,
            entertainment,
            administrative,
            productivity,
            browsing,
            uncategorized
        ]

        // App name patterns for auto-categorization
        static let patterns: [String: [String]] = [
            development: [
                "Xcode", "Visual Studio Code", "VS Code", "Sublime Text", "IntelliJ",
                "PyCharm", "WebStorm", "Terminal", "iTerm", "Simulator",
                "Docker", "Postman", "GitHub Desktop", "Fork", "Tower"
            ],
            communication: [
                "Slack", "Microsoft Teams", "Discord", "Telegram", "WhatsApp",
                "Messages", "Mail", "Outlook", "Zoom", "Google Meet", "Skype"
            ],
            design: [
                "Figma", "Sketch", "Adobe Photoshop", "Adobe Illustrator",
                "Adobe XD", "Canva", "Affinity Designer", "Pixelmator"
            ],
            entertainment: [
                "YouTube", "Netflix", "Spotify", "Apple Music", "Twitch",
                "Steam", "Epic Games", "PlayStation", "Xbox"
            ],
            administrative: [
                "Calendar", "Notes", "Reminders", "System Settings", "System Preferences",
                "Finder", "Preview", "TextEdit", "Pages", "Numbers", "Keynote"
            ],
            productivity: [
                "Notion", "Obsidian", "Bear", "Todoist", "Things",
                "OmniFocus", "Trello", "Asana", "ClickUp"
            ],
            browsing: [
                "Safari", "Google Chrome", "Firefox", "Microsoft Edge", "Brave", "Arc"
            ]
        ]
    }

    // MARK: - Excluded Apps (Privacy)
    enum ExcludedApps {
        static let defaultExclusions = [
            "Keychain Access",
            "1Password",
            "Bitwarden",
            "LastPass",
            "Authy",
            "Banking", // Generic banking apps
            "Private Browsing"
        ]
    }

    // MARK: - User Preferences Keys
    enum PreferenceKeys {
        static let isTrackingEnabled = "isTrackingEnabled"
        static let shouldBlurWindowTitles = "shouldBlurWindowTitles"
        static let shouldStripURLs = "shouldStripURLs"
        static let shouldTrackURLs = "shouldTrackURLs"
        static let idleTimeoutSeconds = "idleTimeoutSeconds"
        static let pollingIntervalSeconds = "pollingIntervalSeconds"
        static let dateFormat = "dateFormat"
        static let use24HourTime = "use24HourTime"
    }

    // MARK: - UI
    enum UI {
        static let activitiesPerPage = 50
        static let recentActivitiesCount = 20
        static let topAppsCount = 5
    }

    // MARK: - Archiving
    enum Archiving {
        static let archiveAfterDays = 180 // Archive activities older than 180 days
    }
}

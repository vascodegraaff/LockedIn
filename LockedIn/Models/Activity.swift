//
//  Activity.swift
//  LockedIn
//
//  Created by Vasco de Graaff on 11/14/25.
//

import Foundation

struct Activity: Identifiable, Codable {
    let id: Int64?
    let appName: String
    let windowTitle: String?
    let url: String?
    let category: String
    let startTime: Date
    var endTime: Date?
    var durationSeconds: Int?
    let isProductive: Bool
    let notes: String?
    let confidenceScore: Double?
    let createdAt: Date

    init(
        id: Int64? = nil,
        appName: String,
        windowTitle: String? = nil,
        url: String? = nil,
        category: String = Constants.Categories.uncategorized,
        startTime: Date = Date(),
        endTime: Date? = nil,
        durationSeconds: Int? = nil,
        isProductive: Bool = false,
        notes: String? = nil,
        confidenceScore: Double? = nil,
        createdAt: Date = Date()
    ) {
        self.id = id
        self.appName = appName
        self.windowTitle = windowTitle
        self.url = url
        self.category = category
        self.startTime = startTime
        self.endTime = endTime
        self.durationSeconds = durationSeconds
        self.isProductive = isProductive
        self.notes = notes
        self.confidenceScore = confidenceScore
        self.createdAt = createdAt
    }

    // Computed property for duration
    var duration: TimeInterval {
        if let durationSeconds = durationSeconds {
            return TimeInterval(durationSeconds)
        }
        if let endTime = endTime {
            return endTime.timeIntervalSince(startTime)
        }
        return Date().timeIntervalSince(startTime)
    }

    // Formatted duration string
    var formattedDuration: String {
        let totalSeconds = Int(duration)
        let hours = totalSeconds / 3600
        let minutes = (totalSeconds % 3600) / 60
        let seconds = totalSeconds % 60

        if hours > 0 {
            return String(format: "%dh %dm", hours, minutes)
        } else if minutes > 0 {
            return String(format: "%dm %ds", minutes, seconds)
        } else {
            return String(format: "%ds", seconds)
        }
    }

    // Check if activity is currently active (no end time)
    var isActive: Bool {
        endTime == nil
    }

    // Create a copy with updated end time
    func withEndTime(_ endTime: Date) -> Activity {
        let duration = Int(endTime.timeIntervalSince(startTime))
        return Activity(
            id: id,
            appName: appName,
            windowTitle: windowTitle,
            url: url,
            category: category,
            startTime: startTime,
            endTime: endTime,
            durationSeconds: duration,
            isProductive: isProductive,
            notes: notes,
            confidenceScore: confidenceScore,
            createdAt: createdAt
        )
    }

    // Create a copy with updated category
    func withCategory(_ category: String) -> Activity {
        Activity(
            id: id,
            appName: appName,
            windowTitle: windowTitle,
            url: url,
            category: category,
            startTime: startTime,
            endTime: endTime,
            durationSeconds: durationSeconds,
            isProductive: isProductive,
            notes: notes,
            confidenceScore: confidenceScore,
            createdAt: createdAt
        )
    }
}

// MARK: - Sample Data for Previews
extension Activity {
    static let sample = Activity(
        id: 1,
        appName: "Xcode",
        windowTitle: "LockedInApp.swift",
        category: Constants.Categories.development,
        startTime: Date().addingTimeInterval(-3600),
        endTime: Date(),
        durationSeconds: 3600,
        isProductive: true
    )

    static let samples = [
        Activity(
            id: 1,
            appName: "Xcode",
            windowTitle: "LockedInApp.swift",
            category: Constants.Categories.development,
            startTime: Date().addingTimeInterval(-7200),
            endTime: Date().addingTimeInterval(-3600),
            durationSeconds: 3600,
            isProductive: true
        ),
        Activity(
            id: 2,
            appName: "Slack",
            windowTitle: "#general",
            category: Constants.Categories.communication,
            startTime: Date().addingTimeInterval(-3600),
            endTime: Date().addingTimeInterval(-3000),
            durationSeconds: 600,
            isProductive: false
        ),
        Activity(
            id: 3,
            appName: "Safari",
            windowTitle: "Swift Documentation",
            url: "https://developer.apple.com",
            category: Constants.Categories.browsing,
            startTime: Date().addingTimeInterval(-3000),
            endTime: Date(),
            durationSeconds: 3000,
            isProductive: true
        )
    ]
}

//
//  DailyStats.swift
//  LockedIn
//
//  Created by Vasco de Graaff on 11/14/25.
//

import Foundation

struct DailyStats: Identifiable, Codable {
    let id: String // Date string in "yyyy-MM-dd" format
    let date: Date
    let totalSeconds: Int
    let productiveSeconds: Int
    let focusScore: Double
    let categoriesBreakdown: [String: Int] // Category name -> seconds
    let mostUsedApp: String?
    let focusSessionsCompleted: Int
    let distractionsCount: Int
    let updatedAt: Date

    init(
        date: Date,
        totalSeconds: Int = 0,
        productiveSeconds: Int = 0,
        focusScore: Double = 0.0,
        categoriesBreakdown: [String: Int] = [:],
        mostUsedApp: String? = nil,
        focusSessionsCompleted: Int = 0,
        distractionsCount: Int = 0,
        updatedAt: Date = Date()
    ) {
        self.date = date.startOfDay
        self.id = date.startOfDay.toString(format: "yyyy-MM-dd")
        self.totalSeconds = totalSeconds
        self.productiveSeconds = productiveSeconds
        self.focusScore = focusScore
        self.categoriesBreakdown = categoriesBreakdown
        self.mostUsedApp = mostUsedApp
        self.focusSessionsCompleted = focusSessionsCompleted
        self.distractionsCount = distractionsCount
        self.updatedAt = updatedAt
    }

    // Computed properties
    var totalDuration: TimeInterval {
        TimeInterval(totalSeconds)
    }

    var productiveDuration: TimeInterval {
        TimeInterval(productiveSeconds)
    }

    var productivityPercentage: Double {
        guard totalSeconds > 0 else { return 0.0 }
        return Double(productiveSeconds) / Double(totalSeconds) * 100.0
    }

    var formattedTotalTime: String {
        formatSeconds(totalSeconds)
    }

    var formattedProductiveTime: String {
        formatSeconds(productiveSeconds)
    }

    // Helper to format seconds into readable time
    private func formatSeconds(_ seconds: Int) -> String {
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

    // Get top categories by time spent
    var topCategories: [(category: String, seconds: Int)] {
        categoriesBreakdown
            .sorted { $0.value > $1.value }
            .map { (category: $0.key, seconds: $0.value) }
    }
}

// MARK: - Date Extensions
extension Date {
    var startOfDay: Date {
        Calendar.current.startOfDay(for: self)
    }

    var endOfDay: Date {
        var components = DateComponents()
        components.day = 1
        components.second = -1
        return Calendar.current.date(byAdding: components, to: startOfDay) ?? self
    }

    func toString(format: String) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = format
        return formatter.string(from: self)
    }

    static func fromString(_ string: String, format: String = "yyyy-MM-dd") -> Date? {
        let formatter = DateFormatter()
        formatter.dateFormat = format
        return formatter.date(from: string)
    }
}

// MARK: - Sample Data
extension DailyStats {
    static let sample = DailyStats(
        date: Date(),
        totalSeconds: 28800, // 8 hours
        productiveSeconds: 21600, // 6 hours
        focusScore: 0.85,
        categoriesBreakdown: [
            Constants.Categories.development: 18000,
            Constants.Categories.communication: 3600,
            Constants.Categories.browsing: 7200
        ],
        mostUsedApp: "Xcode",
        focusSessionsCompleted: 8,
        distractionsCount: 12
    )

    static let samples = [
        DailyStats(
            date: Date(),
            totalSeconds: 28800,
            productiveSeconds: 21600,
            focusScore: 0.85,
            categoriesBreakdown: [
                Constants.Categories.development: 18000,
                Constants.Categories.communication: 3600,
                Constants.Categories.browsing: 7200
            ],
            mostUsedApp: "Xcode",
            focusSessionsCompleted: 8,
            distractionsCount: 12
        ),
        DailyStats(
            date: Date().addingTimeInterval(-86400),
            totalSeconds: 25200,
            productiveSeconds: 18900,
            focusScore: 0.75,
            categoriesBreakdown: [
                Constants.Categories.development: 14400,
                Constants.Categories.design: 4500,
                Constants.Categories.communication: 6300
            ],
            mostUsedApp: "VS Code",
            focusSessionsCompleted: 6,
            distractionsCount: 18
        )
    ]
}

//
//  DatabaseService.swift
//  LockedIn
//
//  Created by Vasco de Graaff on 11/14/25.
//

import Foundation
import SQLite

class DatabaseService {
    static let shared = DatabaseService()

    private var db: Connection?

    // Table definitions
    private let activities = Table("activities")
    private let dailyStats = Table("daily_stats")
    private let excludedApps = Table("excluded_apps")
    private let categories = Table("categories")

    // Activity columns
    private let id = Expression<Int64>("id")
    private let appName = Expression<String>("app_name")
    private let windowTitle = Expression<String?>("window_title")
    private let url = Expression<String?>("url")
    private let category = Expression<String>("category")
    private let startTime = Expression<Date>("start_time")
    private let endTime = Expression<Date?>("end_time")
    private let durationSeconds = Expression<Int?>("duration_seconds")
    private let isProductive = Expression<Bool>("is_productive")
    private let notes = Expression<String?>("notes")
    private let confidenceScore = Expression<Double?>("confidence_score")
    private let createdAt = Expression<Date>("created_at")

    // Daily stats columns
    private let date = Expression<String>("date") // "yyyy-MM-dd"
    private let totalSeconds = Expression<Int>("total_seconds")
    private let productiveSeconds = Expression<Int>("productive_seconds")
    private let focusScore = Expression<Double>("focus_score")
    private let categoriesBreakdown = Expression<String>("categories_breakdown") // JSON
    private let mostUsedApp = Expression<String?>("most_used_app")
    private let focusSessionsCompleted = Expression<Int>("focus_sessions_completed")
    private let distractionsCount = Expression<Int>("distractions_count")
    private let updatedAt = Expression<Date>("updated_at")

    // Excluded apps columns
    private let excludedAppName = Expression<String>("app_name")
    private let reason = Expression<String?>("reason")
    private let addedAt = Expression<Date>("added_at")

    // Category columns
    private let categoryName = Expression<String>("name")
    private let categoryColor = Expression<String>("color")
    private let categoryIsProductive = Expression<Bool>("is_productive")
    private let categoryIsDefault = Expression<Bool>("is_default")

    private init() {
        do {
            db = try Connection(Constants.Database.databasePath)
            try createTables()
            print("✅ Database initialized at: \(Constants.Database.databasePath)")
        } catch {
            print("❌ Database initialization failed: \(error)")
        }
    }

    // MARK: - Table Creation
    private func createTables() throws {
        guard let db = db else { return }

        // Activities table
        try db.run(activities.create(ifNotExists: true) { t in
            t.column(id, primaryKey: .autoincrement)
            t.column(appName)
            t.column(windowTitle)
            t.column(url)
            t.column(category, defaultValue: Constants.Categories.uncategorized)
            t.column(startTime)
            t.column(endTime)
            t.column(durationSeconds)
            t.column(isProductive, defaultValue: false)
            t.column(notes)
            t.column(confidenceScore)
            t.column(createdAt, defaultValue: Date())
        })

        // Create indexes for better query performance
        try db.run(activities.createIndex(startTime, ifNotExists: true))
        try db.run(activities.createIndex(category, ifNotExists: true))
        try db.run(activities.createIndex(appName, ifNotExists: true))

        // Daily stats table
        try db.run(dailyStats.create(ifNotExists: true) { t in
            t.column(date, primaryKey: true)
            t.column(totalSeconds, defaultValue: 0)
            t.column(productiveSeconds, defaultValue: 0)
            t.column(focusScore, defaultValue: 0.0)
            t.column(categoriesBreakdown, defaultValue: "{}")
            t.column(mostUsedApp)
            t.column(focusSessionsCompleted, defaultValue: 0)
            t.column(distractionsCount, defaultValue: 0)
            t.column(updatedAt, defaultValue: Date())
        })

        // Excluded apps table
        try db.run(excludedApps.create(ifNotExists: true) { t in
            t.column(id, primaryKey: .autoincrement)
            t.column(excludedAppName, unique: true)
            t.column(reason)
            t.column(addedAt, defaultValue: Date())
        })

        // Categories table
        try db.run(categories.create(ifNotExists: true) { t in
            t.column(categoryName, primaryKey: true)
            t.column(categoryColor)
            t.column(categoryIsProductive, defaultValue: false)
            t.column(categoryIsDefault, defaultValue: false)
        })

        // Insert default categories if they don't exist
        try insertDefaultCategories()
    }

    // MARK: - Activity CRUD Operations

    func insertActivity(_ activity: Activity) throws -> Int64 {
        guard let db = db else { throw DatabaseError.notInitialized }

        let insert = activities.insert(
            appName <- activity.appName,
            windowTitle <- activity.windowTitle,
            url <- activity.url,
            category <- activity.category,
            startTime <- activity.startTime,
            endTime <- activity.endTime,
            durationSeconds <- activity.durationSeconds,
            isProductive <- activity.isProductive,
            notes <- activity.notes,
            confidenceScore <- activity.confidenceScore,
            createdAt <- activity.createdAt
        )

        return try db.run(insert)
    }

    func updateActivity(_ activity: Activity) throws {
        guard let db = db, let activityId = activity.id else {
            throw DatabaseError.notInitialized
        }

        let activityRow = activities.filter(id == activityId)
        try db.run(activityRow.update(
            appName <- activity.appName,
            windowTitle <- activity.windowTitle,
            url <- activity.url,
            category <- activity.category,
            startTime <- activity.startTime,
            endTime <- activity.endTime,
            durationSeconds <- activity.durationSeconds,
            isProductive <- activity.isProductive,
            notes <- activity.notes,
            confidenceScore <- activity.confidenceScore
        ))
    }

    func getActivities(limit: Int = 100, offset: Int = 0) throws -> [Activity] {
        guard let db = db else { throw DatabaseError.notInitialized }

        var activities: [Activity] = []

        for row in try db.prepare(self.activities.order(startTime.desc).limit(limit, offset: offset)) {
            activities.append(Activity(
                id: row[id],
                appName: row[appName],
                windowTitle: row[windowTitle],
                url: row[url],
                category: row[category],
                startTime: row[startTime],
                endTime: row[endTime],
                durationSeconds: row[durationSeconds],
                isProductive: row[isProductive],
                notes: row[notes],
                confidenceScore: row[confidenceScore],
                createdAt: row[createdAt]
            ))
        }

        return activities
    }

    func getActivities(for date: Date) throws -> [Activity] {
        guard let db = db else { throw DatabaseError.notInitialized }

        let startOfDay = date.startOfDay
        let endOfDay = date.endOfDay

        var activities: [Activity] = []

        let query = self.activities
            .filter(startTime >= startOfDay && startTime <= endOfDay)
            .order(startTime.desc)

        for row in try db.prepare(query) {
            activities.append(Activity(
                id: row[id],
                appName: row[appName],
                windowTitle: row[windowTitle],
                url: row[url],
                category: row[category],
                startTime: row[startTime],
                endTime: row[endTime],
                durationSeconds: row[durationSeconds],
                isProductive: row[isProductive],
                notes: row[notes],
                confidenceScore: row[confidenceScore],
                createdAt: row[createdAt]
            ))
        }

        return activities
    }

    func deleteActivity(_ activityId: Int64) throws {
        guard let db = db else { throw DatabaseError.notInitialized }

        let activity = activities.filter(id == activityId)
        try db.run(activity.delete())
    }

    func deleteAllActivities() throws {
        guard let db = db else { throw DatabaseError.notInitialized }
        try db.run(activities.delete())
    }

    // MARK: - Daily Stats Operations

    func saveDailyStats(_ stats: DailyStats) throws {
        guard let db = db else { throw DatabaseError.notInitialized }

        let categoriesJSON = try JSONEncoder().encode(stats.categoriesBreakdown)
        let categoriesString = String(data: categoriesJSON, encoding: .utf8) ?? "{}"

        let insert = dailyStats.insert(
            or: .replace,
            date <- stats.id,
            totalSeconds <- stats.totalSeconds,
            productiveSeconds <- stats.productiveSeconds,
            focusScore <- stats.focusScore,
            categoriesBreakdown <- categoriesString,
            mostUsedApp <- stats.mostUsedApp,
            focusSessionsCompleted <- stats.focusSessionsCompleted,
            distractionsCount <- stats.distractionsCount,
            updatedAt <- stats.updatedAt
        )

        try db.run(insert)
    }

    func getDailyStats(for date: Date) throws -> DailyStats? {
        guard let db = db else { throw DatabaseError.notInitialized }

        let dateString = date.toString(format: "yyyy-MM-dd")
        let query = dailyStats.filter(self.date == dateString)

        guard let row = try db.pluck(query) else { return nil }

        let categoriesJSON = row[categoriesBreakdown].data(using: .utf8) ?? Data()
        let breakdown = try? JSONDecoder().decode([String: Int].self, from: categoriesJSON)

        return DailyStats(
            date: Date.fromString(row[self.date]) ?? date,
            totalSeconds: row[totalSeconds],
            productiveSeconds: row[productiveSeconds],
            focusScore: row[focusScore],
            categoriesBreakdown: breakdown ?? [:],
            mostUsedApp: row[mostUsedApp],
            focusSessionsCompleted: row[focusSessionsCompleted],
            distractionsCount: row[distractionsCount],
            updatedAt: row[updatedAt]
        )
    }

    // MARK: - Analytics & Aggregation

    func calculateDailyStats(for date: Date) throws -> DailyStats {
        let activities = try getActivities(for: date)

        var totalSeconds = 0
        var productiveSeconds = 0
        var categoriesBreakdown: [String: Int] = [:]
        var appUsage: [String: Int] = [:]

        for activity in activities {
            let duration = Int(activity.duration)
            totalSeconds += duration

            if activity.isProductive {
                productiveSeconds += duration
            }

            // Aggregate by category
            categoriesBreakdown[activity.category, default: 0] += duration

            // Track app usage
            appUsage[activity.appName, default: 0] += duration
        }

        // Find most used app
        let mostUsedApp = appUsage.max(by: { $0.value < $1.value })?.key

        // Calculate focus score (simple version for now)
        let focusScore = totalSeconds > 0 ? Double(productiveSeconds) / Double(totalSeconds) : 0.0

        return DailyStats(
            date: date,
            totalSeconds: totalSeconds,
            productiveSeconds: productiveSeconds,
            focusScore: focusScore,
            categoriesBreakdown: categoriesBreakdown,
            mostUsedApp: mostUsedApp,
            focusSessionsCompleted: 0,
            distractionsCount: 0
        )
    }

    func getTodayStats() throws -> DailyStats {
        let today = Date()
        if let stats = try getDailyStats(for: today) {
            return stats
        }
        return try calculateDailyStats(for: today)
    }

    // MARK: - Excluded Apps

    func getExcludedApps() throws -> [String] {
        guard let db = db else { throw DatabaseError.notInitialized }

        var apps: [String] = []
        for row in try db.prepare(excludedApps) {
            apps.append(row[excludedAppName])
        }
        return apps
    }

    func addExcludedApp(_ appName: String, reason: String? = nil) throws {
        guard let db = db else { throw DatabaseError.notInitialized }

        let insert = excludedApps.insert(
            or: .ignore,
            excludedAppName <- appName,
            self.reason <- reason,
            addedAt <- Date()
        )

        try db.run(insert)
    }

    func removeExcludedApp(_ appName: String) throws {
        guard let db = db else { throw DatabaseError.notInitialized }

        let app = excludedApps.filter(excludedAppName == appName)
        try db.run(app.delete())
    }

    // MARK: - Query Helpers

    func getTopApps(for date: Date, limit: Int = 5) throws -> [(app: String, duration: Int)] {
        let activities = try getActivities(for: date)

        var appDurations: [String: Int] = [:]
        for activity in activities {
            appDurations[activity.appName, default: 0] += Int(activity.duration)
        }

        return appDurations
            .sorted { $0.value > $1.value }
            .prefix(limit)
            .map { (app: $0.key, duration: $0.value) }
    }

    func getTotalTimeToday() throws -> Int {
        let stats = try getTodayStats()
        return stats.totalSeconds
    }

    // MARK: - Category Management

    private func insertDefaultCategories() throws {
        guard let db = db else { return }

        for category in Category.all {
            let insert = categories.insert(
                or: .ignore,
                categoryName <- category.name,
                categoryColor <- category.color,
                categoryIsProductive <- category.isProductive,
                categoryIsDefault <- true
            )
            try db.run(insert)
        }
    }

    func getAllCategories() throws -> [Category] {
        guard let db = db else { throw DatabaseError.notInitialized }

        var result: [Category] = []
        for row in try db.prepare(categories) {
            result.append(Category(
                id: row[categoryName],
                name: row[categoryName],
                color: row[categoryColor],
                isProductive: row[categoryIsProductive]
            ))
        }
        return result
    }

    func addCategory(_ category: Category) throws {
        guard let db = db else { throw DatabaseError.notInitialized }

        let insert = categories.insert(
            categoryName <- category.name,
            categoryColor <- category.color,
            categoryIsProductive <- category.isProductive,
            categoryIsDefault <- false
        )
        try db.run(insert)
    }

    func updateCategory(_ category: Category) throws {
        guard let db = db else { throw DatabaseError.notInitialized }

        let categoryRow = categories.filter(categoryName == category.name)
        try db.run(categoryRow.update(
            categoryColor <- category.color,
            categoryIsProductive <- category.isProductive
        ))
    }

    func deleteCategory(_ categoryName: String) throws {
        guard let db = db else { throw DatabaseError.notInitialized }

        // Check if it's a default category
        let categoryRow = categories.filter(self.categoryName == categoryName)
        if let row = try db.pluck(categoryRow), row[categoryIsDefault] {
            throw DatabaseError.deleteFailed // Can't delete default categories
        }

        try db.run(categoryRow.delete())
    }

    func getCategoryByName(_ name: String) throws -> Category? {
        guard let db = db else { throw DatabaseError.notInitialized }

        let query = categories.filter(categoryName == name)
        guard let row = try db.pluck(query) else { return nil }

        return Category(
            id: row[categoryName],
            name: row[categoryName],
            color: row[categoryColor],
            isProductive: row[categoryIsProductive]
        )
    }
}

// MARK: - Errors
enum DatabaseError: Error {
    case notInitialized
    case insertFailed
    case updateFailed
    case deleteFailed

    var localizedDescription: String {
        switch self {
        case .notInitialized:
            return "Database not initialized"
        case .insertFailed:
            return "Failed to insert record"
        case .updateFailed:
            return "Failed to update record"
        case .deleteFailed:
            return "Failed to delete record"
        }
    }
}

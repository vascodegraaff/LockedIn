//
//  ActivityCategorizer.swift
//  LockedIn
//
//  Created by Vasco de Graaff on 11/14/25.
//

import Foundation

class ActivityCategorizer {
    static let shared = ActivityCategorizer()

    private init() {}

    // MARK: - Categorization

    /// Categorize an activity based on app name and window title
    /// Returns the category name
    func categorize(appName: String, windowTitle: String? = nil) -> String {
        // First, try rule-based categorization
        if let category = categorizeByRules(appName: appName, windowTitle: windowTitle) {
            return category
        }

        // TODO: Phase 2 - Try ML model categorization
        // if let category = categorizeByML(appName: appName, windowTitle: windowTitle) {
        //     return category
        // }

        // Default to uncategorized
        return Constants.Categories.uncategorized
    }

    // MARK: - Rule-Based Categorization

    private func categorizeByRules(appName: String, windowTitle: String?) -> String? {
        let lowerAppName = appName.lowercased()

        // Check each category's patterns
        for (category, patterns) in Constants.Categories.patterns {
            for pattern in patterns {
                if lowerAppName.contains(pattern.lowercased()) {
                    return category
                }
            }
        }

        // Check window title for additional hints
        if let windowTitle = windowTitle?.lowercased() {
            // Development hints
            if windowTitle.contains(".swift") ||
               windowTitle.contains(".py") ||
               windowTitle.contains(".js") ||
               windowTitle.contains(".ts") ||
               windowTitle.contains(".go") ||
               windowTitle.contains(".java") ||
               windowTitle.contains(".rs") ||
               windowTitle.contains("github") ||
               windowTitle.contains("stackoverflow") {
                return Constants.Categories.development
            }

            // Design hints
            if windowTitle.contains("figma") ||
               windowTitle.contains("sketch") ||
               windowTitle.contains("design") {
                return Constants.Categories.design
            }

            // Entertainment hints (video platforms)
            if windowTitle.contains("youtube") ||
               windowTitle.contains("netflix") ||
               windowTitle.contains("twitch") ||
               windowTitle.contains("spotify") {
                return Constants.Categories.entertainment
            }
        }

        return nil
    }

    // MARK: - ML-Based Categorization (Phase 2)

    // TODO: Implement ML categorization with Core ML
    /*
    private func categorizeByML(appName: String, windowTitle: String?) -> String? {
        // Load Core ML model
        // Prepare input features
        // Get prediction with confidence score
        // Return category if confidence > threshold
        return nil
    }
    */

    // MARK: - User Learning

    /// Record user's manual categorization for future learning
    func recordUserCategorization(appName: String, windowTitle: String?, category: String) {
        // TODO: Phase 2 - Store user corrections for ML training
        // For now, we could just log it
        print("📚 User categorized '\(appName)' as '\(category)'")
    }

    // MARK: - Category Suggestions

    /// Get category suggestions based on app name and window title
    /// Returns array of (category, confidence) tuples
    func suggestCategories(appName: String, windowTitle: String?) -> [(category: String, confidence: Double)] {
        var suggestions: [(String, Double)] = []

        // Get rule-based match
        if let ruleCategory = categorizeByRules(appName: appName, windowTitle: windowTitle) {
            suggestions.append((ruleCategory, 1.0))
        }

        // TODO: Phase 2 - Add ML-based suggestions
        // Get ML predictions with confidence scores

        // Add uncategorized as fallback
        if suggestions.isEmpty {
            suggestions.append((Constants.Categories.uncategorized, 0.5))
        }

        return suggestions
    }

    // MARK: - Productivity Detection

    /// Determine if an activity is productive based on category
    func isProductive(category: String) -> Bool {
        let productiveCategories = [
            Constants.Categories.development,
            Constants.Categories.design,
            Constants.Categories.productivity
        ]

        return productiveCategories.contains(category)
    }

    /// Determine if an activity is productive based on app and window
    func isProductive(appName: String, windowTitle: String?) -> Bool {
        let category = categorize(appName: appName, windowTitle: windowTitle)
        return isProductive(category: category)
    }
}

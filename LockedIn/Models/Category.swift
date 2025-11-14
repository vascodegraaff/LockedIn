//
//  Category.swift
//  LockedIn
//
//  Created by Vasco de Graaff on 11/14/25.
//

import Foundation
import SwiftUI

struct Category: Identifiable, Codable, Hashable {
    let id: String
    let name: String
    let color: String
    let isProductive: Bool

    init(id: String? = nil, name: String, color: String = "#3498DB", isProductive: Bool = false) {
        self.id = id ?? name
        self.name = name
        self.color = color
        self.isProductive = isProductive
    }

    // Convert hex color to SwiftUI Color
    var swiftUIColor: Color {
        Color(hex: color) ?? .blue
    }
}

// MARK: - Predefined Categories
extension Category {
    static let development = Category(
        name: Constants.Categories.development,
        color: "#2ECC71",
        isProductive: true
    )

    static let communication = Category(
        name: Constants.Categories.communication,
        color: "#3498DB",
        isProductive: false
    )

    static let design = Category(
        name: Constants.Categories.design,
        color: "#9B59B6",
        isProductive: true
    )

    static let entertainment = Category(
        name: Constants.Categories.entertainment,
        color: "#E74C3C",
        isProductive: false
    )

    static let administrative = Category(
        name: Constants.Categories.administrative,
        color: "#F39C12",
        isProductive: false
    )

    static let productivity = Category(
        name: Constants.Categories.productivity,
        color: "#1ABC9C",
        isProductive: true
    )

    static let browsing = Category(
        name: Constants.Categories.browsing,
        color: "#34495E",
        isProductive: false
    )

    static let uncategorized = Category(
        name: Constants.Categories.uncategorized,
        color: "#95A5A6",
        isProductive: false
    )

    static let all: [Category] = [
        development,
        communication,
        design,
        entertainment,
        administrative,
        productivity,
        browsing,
        uncategorized
    ]

    // Get category by name
    static func byName(_ name: String) -> Category {
        // Try database first
        if let category = try? DatabaseService.shared.getCategoryByName(name) {
            return category
        }
        // Fall back to default categories
        return all.first { $0.name == name } ?? uncategorized
    }
}

// MARK: - Color Extension for Hex Support
extension Color {
    init?(hex: String) {
        var hexSanitized = hex.trimmingCharacters(in: .whitespacesAndNewlines)
        hexSanitized = hexSanitized.replacingOccurrences(of: "#", with: "")

        var rgb: UInt64 = 0

        guard Scanner(string: hexSanitized).scanHexInt64(&rgb) else {
            return nil
        }

        let length = hexSanitized.count
        let r, g, b, a: Double

        if length == 6 {
            r = Double((rgb & 0xFF0000) >> 16) / 255.0
            g = Double((rgb & 0x00FF00) >> 8) / 255.0
            b = Double(rgb & 0x0000FF) / 255.0
            a = 1.0
        } else if length == 8 {
            r = Double((rgb & 0xFF000000) >> 24) / 255.0
            g = Double((rgb & 0x00FF0000) >> 16) / 255.0
            b = Double((rgb & 0x0000FF00) >> 8) / 255.0
            a = Double(rgb & 0x000000FF) / 255.0
        } else {
            return nil
        }

        self.init(.sRGB, red: r, green: g, blue: b, opacity: a)
    }

    func toHex() -> String? {
        guard let components = cgColor?.components, components.count >= 3 else {
            return nil
        }

        let r = Float(components[0])
        let g = Float(components[1])
        let b = Float(components[2])

        return String(format: "#%02lX%02lX%02lX",
                     lroundf(r * 255),
                     lroundf(g * 255),
                     lroundf(b * 255))
    }
}

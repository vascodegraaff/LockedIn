//
//  CalendarView.swift
//  LockedIn
//
//  Created by Vasco de Graaff on 11/14/25.
//

import SwiftUI

struct CalendarView: View {
    @Environment(AppState.self) private var appState
    @State private var selectedDate: Date = Date()
    @State private var activities: [Activity] = []
    @State private var isLoading = false

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // Date picker header
                DatePickerHeader(selectedDate: $selectedDate)
                    .padding()

                Divider()

                // Timeline view
                if isLoading {
                    ProgressView()
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else if activities.isEmpty {
                    EmptyStateView(date: selectedDate)
                } else {
                    TimelineView(activities: activities, selectedDate: selectedDate)
                }
            }
            .navigationTitle("Time Entries")
            .task(id: selectedDate) {
                await loadActivities()
            }
        }
    }

    private func loadActivities() async {
        isLoading = true
        do {
            activities = try DatabaseService.shared.getActivities(for: selectedDate)
                .sorted { $0.startTime < $1.startTime }
        } catch {
            print("Error loading activities: \(error)")
            activities = []
        }
        isLoading = false
    }
}

// MARK: - Date Picker Header
struct DatePickerHeader: View {
    @Binding var selectedDate: Date

    var body: some View {
        HStack {
            // Previous day button
            Button(action: { previousDay() }) {
                Image(systemName: "chevron.left")
                    .font(.title3)
            }
            .keyboardShortcut(.leftArrow, modifiers: [])

            Spacer()

            // Date picker
            DatePicker(
                "",
                selection: $selectedDate,
                displayedComponents: [.date]
            )
            .labelsHidden()
            .datePickerStyle(.compact)

            // Today button
            if !Calendar.current.isDateInToday(selectedDate) {
                Button("Today") {
                    selectedDate = Date()
                }
                .buttonStyle(.bordered)
            }

            Spacer()

            // Next day button
            Button(action: { nextDay() }) {
                Image(systemName: "chevron.right")
                    .font(.title3)
            }
            .keyboardShortcut(.rightArrow, modifiers: [])
            .disabled(Calendar.current.isDateInToday(selectedDate))
        }
    }

    private func previousDay() {
        selectedDate = Calendar.current.date(byAdding: .day, value: -1, to: selectedDate) ?? selectedDate
    }

    private func nextDay() {
        guard !Calendar.current.isDateInToday(selectedDate) else { return }
        selectedDate = Calendar.current.date(byAdding: .day, value: 1, to: selectedDate) ?? selectedDate
    }
}

// MARK: - Timeline View
struct TimelineView: View {
    let activities: [Activity]
    let selectedDate: Date

    // Timeline configuration
    private let hourHeight: CGFloat = 80
    private let hours = Array(0...23)
    private let leftMargin: CGFloat = 70

    // Group activities by category into continuous blocks
    private var categoryBlocks: [CategoryBlock] {
        // First, filter out very short activities (rapid switches)
        let minDuration: TimeInterval = 30 // Ignore activities shorter than 30 seconds
        let significantActivities = activities.filter { $0.duration >= minDuration }

        var blocks: [CategoryBlock] = []
        var currentBlock: CategoryBlock?

        for activity in significantActivities {
            if let block = currentBlock, block.category == activity.category,
               let lastEnd = block.endTime, activity.startTime.timeIntervalSince(lastEnd) < 60 {
                // Extend current block
                currentBlock?.activities.append(activity)
                currentBlock?.endTime = activity.endTime ?? activity.startTime.addingTimeInterval(activity.duration)
            } else {
                // Save current block and start new one
                if let block = currentBlock {
                    blocks.append(block)
                }
                currentBlock = CategoryBlock(
                    category: activity.category,
                    startTime: activity.startTime,
                    endTime: activity.endTime ?? activity.startTime.addingTimeInterval(activity.duration),
                    activities: [activity]
                )
            }
        }

        // Add final block
        if let block = currentBlock {
            blocks.append(block)
        }

        // Resolve overlapping blocks by merging them
        return mergeOverlappingBlocks(blocks)
    }

    // Merge overlapping blocks to prevent visual overlap
    private func mergeOverlappingBlocks(_ blocks: [CategoryBlock]) -> [CategoryBlock] {
        guard !blocks.isEmpty else { return [] }

        // First, sort blocks by start time
        let sortedBlocks = blocks.sorted { $0.startTime < $1.startTime }

        var merged: [CategoryBlock] = []
        var current = sortedBlocks[0]

        for i in 1..<sortedBlocks.count {
            let next = sortedBlocks[i]

            // Check if blocks overlap (with a small buffer)
            if let currentEnd = current.endTime, next.startTime < currentEnd.addingTimeInterval(5) {
                // Blocks overlap - merge them by extending the current block
                // and keeping activities from both
                if let nextEnd = next.endTime, nextEnd > currentEnd {
                    current.endTime = nextEnd
                }
                current.activities.append(contentsOf: next.activities)
            } else {
                // No overlap - save current and move to next
                merged.append(current)
                current = next
            }
        }

        // Add the last block
        merged.append(current)

        return merged
    }

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                HStack(spacing: 0) {
                    // Time labels
                    VStack(spacing: 0) {
                        ForEach(hours, id: \.self) { hour in
                            HStack {
                                Text(formatHour(hour))
                                    .font(.system(size: 13, weight: .medium))
                                    .foregroundColor(.secondary)
                                    .frame(width: 60, alignment: .trailing)
                                    .offset(y: -8)
                                Spacer()
                            }
                            .frame(height: hourHeight, alignment: .top)
                            .id(hour)
                        }
                    }
                    .frame(width: leftMargin)

                    // Content area with grid lines and blocks
                    ZStack(alignment: .topLeading) {
                        // Grid lines
                        VStack(spacing: 0) {
                            ForEach(hours, id: \.self) { hour in
                                VStack(spacing: 0) {
                                    Divider()
                                        .background(Color.gray.opacity(0.2))
                                    Spacer()
                                }
                                .frame(height: hourHeight)
                            }
                        }

                        // Category blocks
                        ForEach(categoryBlocks) { block in
                            CategoryBlockView(
                                block: block,
                                hourHeight: hourHeight,
                                leftMargin: 0
                            )
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.leading, 12)
                }
            }
            .onAppear {
                // Scroll to current hour or first activity
                let scrollTarget = Calendar.current.isDateInToday(selectedDate) ?
                    Calendar.current.component(.hour, from: Date()) :
                    (activities.first.map { Calendar.current.component(.hour, from: $0.startTime) } ?? 9)

                DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                    withAnimation {
                        proxy.scrollTo(max(scrollTarget - 2, 0), anchor: .top)
                    }
                }
            }
        }
    }

    private func formatHour(_ hour: Int) -> String {
        let period = hour < 12 ? "AM" : "PM"
        let displayHour = hour == 0 ? 12 : (hour > 12 ? hour - 12 : hour)
        return "\(displayHour):00 \(period)"
    }
}

// MARK: - Category Block Model
struct CategoryBlock: Identifiable {
    let id = UUID()
    let category: String
    let startTime: Date
    var endTime: Date?
    var activities: [Activity]

    var duration: TimeInterval {
        guard let endTime = endTime else { return 0 }
        return endTime.timeIntervalSince(startTime)
    }

    var totalDuration: TimeInterval {
        activities.reduce(0) { $0 + $1.duration }
    }

    // Determine the primary category (most time spent)
    var primaryCategory: String {
        guard !activities.isEmpty else { return category }

        var categoryDurations: [String: TimeInterval] = [:]
        for activity in activities {
            categoryDurations[activity.category, default: 0] += activity.duration
        }

        return categoryDurations.max(by: { $0.value < $1.value })?.key ?? category
    }

    // Group activities by app
    var appBreakdown: [(app: String, duration: TimeInterval)] {
        var appDurations: [String: TimeInterval] = [:]
        for activity in activities {
            appDurations[activity.appName, default: 0] += activity.duration
        }
        return appDurations
            .sorted { $0.value > $1.value }
            .map { (app: $0.key, duration: $0.value) }
    }

    // Group activities by category
    var categoryBreakdown: [(category: String, duration: TimeInterval)] {
        var categoryDurations: [String: TimeInterval] = [:]
        for activity in activities {
            categoryDurations[activity.category, default: 0] += activity.duration
        }
        return categoryDurations
            .sorted { $0.value > $1.value }
            .map { (category: $0.key, duration: $0.value) }
    }
}

// MARK: - Category Block View
struct CategoryBlockView: View {
    let block: CategoryBlock
    let hourHeight: CGFloat
    let leftMargin: CGFloat

    @State private var isHovering = false

    private var category: Category {
        Category.byName(block.primaryCategory)
    }

    private var hasMixedCategories: Bool {
        block.categoryBreakdown.count > 1
    }

    private var position: CGRect {
        let calendar = Calendar.current

        // Get start time components
        let startHour = calendar.component(.hour, from: block.startTime)
        let startMinute = calendar.component(.minute, from: block.startTime)
        let startSecond = calendar.component(.second, from: block.startTime)

        // Calculate Y position (top offset)
        let startOffset = Double(startHour) + Double(startMinute) / 60.0 + Double(startSecond) / 3600.0
        let yPosition = startOffset * hourHeight

        // Calculate height based on duration
        let durationHours = block.duration / 3600.0
        let blockHeight = max(durationHours * hourHeight, 8) // Minimum height of 8 for smaller slices

        return CGRect(x: 0, y: yPosition, width: 0, height: blockHeight)
    }

    private var shouldShowDetails: Bool {
        position.height > 30
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            if shouldShowDetails {
                HStack(spacing: 6) {
                    // Category indicator
                    RoundedRectangle(cornerRadius: 2)
                        .fill(category.swiftUIColor)
                        .frame(width: 4)

                    VStack(alignment: .leading, spacing: 2) {
                        // Category name
                        HStack(spacing: 4) {
                            Text(block.primaryCategory)
                                .font(.system(size: 13, weight: .medium))
                                .lineLimit(1)

                            if hasMixedCategories {
                                Text("(\(block.categoryBreakdown.count))")
                                    .font(.system(size: 10, weight: .regular))
                                    .foregroundColor(.secondary)
                            }
                        }

                        // Time info
                        Text(timeString)
                            .font(.system(size: 11))
                            .foregroundColor(.secondary)
                            .lineLimit(1)
                    }

                    Spacer()
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 6)
            } else {
                // For small blocks, just show colored bar
                HStack(spacing: 6) {
                    RoundedRectangle(cornerRadius: 2)
                        .fill(category.swiftUIColor)
                        .frame(width: 4)

                    Text(block.primaryCategory)
                        .font(.system(size: 10, weight: .medium))
                        .lineLimit(1)

                    if hasMixedCategories {
                        Text("(\(block.categoryBreakdown.count))")
                            .font(.system(size: 8, weight: .regular))
                            .foregroundColor(.secondary)
                    }

                    Spacer()
                }
                .padding(.horizontal, 6)
                .padding(.vertical, 3)
            }
        }
        .frame(height: position.height)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 6)
                .fill(category.swiftUIColor.opacity(isHovering ? 0.3 : 0.2))
                .overlay(
                    RoundedRectangle(cornerRadius: 6)
                        .strokeBorder(category.swiftUIColor.opacity(0.4), lineWidth: isHovering ? 1.5 : 1)
                )
        )
        .offset(y: position.minY)
        .padding(.trailing, 12)
        .onHover { hovering in
            withAnimation(.easeInOut(duration: 0.15)) {
                isHovering = hovering
            }
        }
        .overlay(alignment: .topLeading) {
            if isHovering {
                AppBreakdownPopover(block: block, category: category)
                    .offset(x: 8, y: 8)
                    .transition(.opacity.combined(with: .scale(scale: 0.95, anchor: .topLeading)))
                    .zIndex(1000)
            }
        }
        .zIndex(isHovering ? 999 : 1)
    }

    private var timeString: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "h:mm a"

        let startTime = formatter.string(from: block.startTime)

        if let endTime = block.endTime {
            let endTimeStr = formatter.string(from: endTime)
            return "\(startTime) - \(endTimeStr)"
        } else {
            return startTime
        }
    }
}

// MARK: - App Breakdown Popover
struct AppBreakdownPopover: View {
    let block: CategoryBlock
    let category: Category

    private var hasMixedCategories: Bool {
        block.categoryBreakdown.count > 1
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            // Header
            HStack(spacing: 6) {
                Circle()
                    .fill(category.swiftUIColor)
                    .frame(width: 10, height: 10)

                Text(block.primaryCategory)
                    .font(.system(size: 12, weight: .semibold))

                Spacer()

                Text(formatDuration(block.totalDuration))
                    .font(.system(size: 11))
                    .foregroundColor(.secondary)
            }

            // Show URLs if available
            if let firstURL = block.activities.first(where: { $0.url != nil })?.url {
                Text(formatURL(firstURL))
                    .font(.system(size: 10))
                    .foregroundColor(.secondary)
                    .lineLimit(1)
                    .truncationMode(.middle)
            }

            if hasMixedCategories || block.appBreakdown.count > 1 {
                Divider()

                // App breakdown
                VStack(alignment: .leading, spacing: 4) {
                    ForEach(block.appBreakdown.prefix(5), id: \.app) { item in
                        HStack(spacing: 6) {
                            Text(item.app)
                                .font(.system(size: 11))
                                .lineLimit(1)

                            Spacer()

                            Text(formatDuration(item.duration))
                                .font(.system(size: 10))
                                .foregroundColor(.secondary)
                        }
                    }
                }
            }
        }
        .padding(10)
        .frame(minWidth: 180, maxWidth: 220)
        .background(
            RoundedRectangle(cornerRadius: 8)
                .fill(Color(nsColor: .controlBackgroundColor))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 8)
                .strokeBorder(Color.gray.opacity(0.2), lineWidth: 1)
        )
        .shadow(color: .black.opacity(0.2), radius: 8, x: 0, y: 2)
    }

    private func formatDuration(_ duration: TimeInterval) -> String {
        let totalSeconds = Int(duration)
        let hours = totalSeconds / 3600
        let minutes = (totalSeconds % 3600) / 60

        if hours > 0 {
            return String(format: "%dh %dm", hours, minutes)
        } else if minutes > 0 {
            return String(format: "%dm", minutes)
        } else {
            return String(format: "%ds", totalSeconds)
        }
    }

    private func formatURL(_ urlString: String) -> String {
        // Remove protocol and www for cleaner display
        var cleanURL = urlString
            .replacingOccurrences(of: "https://", with: "")
            .replacingOccurrences(of: "http://", with: "")
            .replacingOccurrences(of: "www.", with: "")

        // Remove trailing slash
        if cleanURL.hasSuffix("/") {
            cleanURL = String(cleanURL.dropLast())
        }

        return cleanURL
    }
}

// MARK: - Empty State
struct EmptyStateView: View {
    let date: Date

    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: "calendar.badge.clock")
                .font(.system(size: 48))
                .foregroundColor(.secondary)

            Text("No activities recorded")
                .font(.headline)

            Text("No tracked activities for \(formattedDate)")
                .font(.subheadline)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var formattedDate: String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        return formatter.string(from: date)
    }
}

// MARK: - Preview
#Preview {
    CalendarView()
        .environment(AppState.shared)
        .frame(width: 800, height: 600)
}

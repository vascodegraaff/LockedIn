//
//  ActivityListView.swift
//  LockedIn
//
//  Created by Vasco de Graaff on 11/14/25.
//

import SwiftUI

struct ActivityListView: View {
    @Environment(AppState.self) private var appState
    @State private var searchText = ""
    @State private var selectedActivity: Activity?
    @State private var showingRecategorize = false

    private var filteredActivities: [Activity] {
        if searchText.isEmpty {
            return appState.recentActivities
        } else {
            return appState.recentActivities.filter {
                $0.appName.localizedCaseInsensitiveContains(searchText) ||
                ($0.windowTitle?.localizedCaseInsensitiveContains(searchText) ?? false)
            }
        }
    }

    var body: some View {
        NavigationStack {
            HStack(spacing: 0) {
                // Left side: Categories
                VStack(alignment: .leading, spacing: 0) {
                    Text("Categories")
                        .font(.headline)
                        .padding()

                    Divider()

                    ScrollView {
                        VStack(spacing: 1) {
                            ForEach(appState.topCategoriesToday, id: \.category) { item in
                                CategoryListRow(
                                    category: item.category,
                                    duration: item.duration
                                )
                            }
                        }
                    }
                }
                .frame(maxWidth: .infinity)
                .background(Color(nsColor: .controlBackgroundColor))

                Divider()

                // Right side: Apps and Websites
                VStack(alignment: .leading, spacing: 0) {
                    Text("Apps & Websites")
                        .font(.headline)
                        .padding()

                    Divider()

                    ScrollView {
                        VStack(spacing: 1) {
                            // Apps section
                            ForEach(appState.topAppsToday, id: \.app) { item in
                                AppListRow(
                                    name: item.app,
                                    duration: item.duration,
                                    isWebsite: false
                                )
                            }

                            // Websites section
                            if !appState.topWebsitesToday.isEmpty {
                                Divider()
                                    .padding(.vertical, 8)

                                ForEach(appState.topWebsitesToday, id: \.url) { item in
                                    AppListRow(
                                        name: item.url,
                                        duration: item.duration,
                                        isWebsite: true
                                    )
                                }
                            }
                        }
                    }
                }
                .frame(maxWidth: .infinity)
            }
            .navigationTitle("Activity Overview")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button(action: {
                        Task {
                            await appState.refreshData()
                        }
                    }) {
                        Label("Refresh", systemImage: "arrow.clockwise")
                    }
                }
            }
        }
        .task {
            await appState.refreshData()
        }
    }
}

struct CategoryListRow: View {
    let category: String
    let duration: Int

    var body: some View {
        HStack(spacing: 12) {
            // Category color indicator
            Circle()
                .fill(Category.byName(category).swiftUIColor)
                .frame(width: 12, height: 12)

            // Category name
            Text(category)
                .font(.body)

            Spacer()

            // Duration
            Text(formatDuration(duration))
                .font(.body)
                .foregroundStyle(.secondary)
        }
        .padding(.horizontal)
        .padding(.vertical, 12)
        .background(Color(nsColor: .controlBackgroundColor))
    }

    private func formatDuration(_ seconds: Int) -> String {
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
}

struct AppListRow: View {
    let name: String
    let duration: Int
    let isWebsite: Bool

    var body: some View {
        HStack(spacing: 12) {
            // Icon
            Image(systemName: isWebsite ? "globe" : "app.badge")
                .foregroundStyle(.secondary)
                .frame(width: 20)

            // Name
            VStack(alignment: .leading, spacing: 2) {
                Text(name)
                    .font(.body)
                    .lineLimit(1)

                if isWebsite {
                    Text("Website")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            Spacer()

            // Duration
            Text(formatDuration(duration))
                .font(.body)
                .foregroundStyle(.secondary)
        }
        .padding(.horizontal)
        .padding(.vertical, 12)
    }

    private func formatDuration(_ seconds: Int) -> String {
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
}

struct ActivityRow: View {
    let activity: Activity

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            // Category indicator
            Circle()
                .fill(Category.byName(activity.category).swiftUIColor)
                .frame(width: 10, height: 10)
                .padding(.top, 4)

            VStack(alignment: .leading, spacing: 4) {
                // App name and time
                HStack {
                    Text(activity.appName)
                        .font(.headline)

                    Spacer()

                    Text(activity.startTime.formatted(date: .omitted, time: .shortened))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                // Window title
                if let windowTitle = activity.windowTitle, !windowTitle.isEmpty {
                    Text(windowTitle)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                }

                // URL
                if let url = activity.url {
                    Text(url)
                        .font(.caption)
                        .foregroundStyle(.blue)
                        .lineLimit(1)
                }

                // Metadata
                HStack {
                    Label(activity.category, systemImage: "tag.fill")
                        .font(.caption)
                        .foregroundStyle(.secondary)

                    Spacer()

                    Text(activity.formattedDuration)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .padding(.vertical, 4)
    }
}

struct RecategorizeSheet: View {
    @Environment(AppState.self) private var appState
    @Environment(\.dismiss) private var dismiss

    let activity: Activity
    @State private var selectedCategory: String
    @State private var categories: [Category] = []

    init(activity: Activity) {
        self.activity = activity
        self._selectedCategory = State(initialValue: activity.category)
    }

    var body: some View {
        VStack(spacing: 20) {
            Text("Recategorize Activity")
                .font(.title2)
                .fontWeight(.bold)

            Divider()

            // Activity info
            VStack(alignment: .leading, spacing: 8) {
                Text(activity.appName)
                    .font(.headline)

                if let windowTitle = activity.windowTitle {
                    Text(windowTitle)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding()
            .background(Color(nsColor: .controlBackgroundColor))
            .cornerRadius(8)

            // Category picker
            VStack(alignment: .leading, spacing: 12) {
                Text("Select Category")
                    .font(.headline)

                LazyVGrid(columns: [GridItem(.adaptive(minimum: 120))], spacing: 12) {
                    ForEach(categories) { category in
                        CategoryButton(
                            category: category,
                            isSelected: selectedCategory == category.name
                        ) {
                            selectedCategory = category.name
                        }
                    }
                }
            }

            Spacer()

            // Actions
            HStack {
                Button("Cancel") {
                    dismiss()
                }
                .keyboardShortcut(.cancelAction)

                Spacer()

                Button("Save") {
                    Task {
                        await appState.recategorizeActivity(activity, to: selectedCategory)
                        dismiss()
                    }
                }
                .keyboardShortcut(.defaultAction)
                .disabled(selectedCategory == activity.category)
            }
        }
        .padding()
        .frame(width: 500, height: 500)
        .onAppear {
            // Load categories from database
            do {
                categories = try DatabaseService.shared.getAllCategories()
            } catch {
                // Fall back to default categories
                categories = Category.all
            }
        }
    }
}

struct CategoryButton: View {
    let category: Category
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 8) {
                Circle()
                    .fill(category.swiftUIColor)
                    .frame(width: 24, height: 24)
                    .overlay {
                        if isSelected {
                            Image(systemName: "checkmark")
                                .foregroundColor(.white)
                                .font(.caption.bold())
                        }
                    }

                Text(category.name)
                    .font(.caption)
                    .multilineTextAlignment(.center)
            }
            .padding()
            .frame(maxWidth: .infinity)
            .background(isSelected ? category.swiftUIColor.opacity(0.2) : Color(nsColor: .controlBackgroundColor))
            .cornerRadius(8)
            .overlay(
                RoundedRectangle(cornerRadius: 8)
                    .stroke(isSelected ? category.swiftUIColor : Color.clear, lineWidth: 2)
            )
        }
        .buttonStyle(.plain)
    }
}

#Preview {
    ActivityListView()
        .environment(AppState.shared)
}

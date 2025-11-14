//
//  SettingsView.swift
//  LockedIn
//
//  Created by Vasco de Graaff on 11/14/25.
//

import SwiftUI

struct SettingsView: View {
    @Environment(AppState.self) private var appState
    @State private var preferences = UserPreferences.shared
    @State private var showingClearDataAlert = false
    @State private var newExcludedApp = ""
    @State private var showingAddCategory = false
    @State private var editingCategory: Category?
    @State private var categories: [Category] = []
    @State private var urlTestResult = ""
    @State private var showingURLTest = false

    var body: some View {
        Form {
            // Tracking Settings
            Section("Tracking") {
                Toggle("Enable Tracking", isOn: $preferences.isTrackingEnabled)
                    .onChange(of: preferences.isTrackingEnabled) { _, newValue in
                        if newValue {
                            appState.startTracking()
                        } else {
                            appState.stopTracking()
                        }
                    }

                HStack {
                    Text("Idle Timeout")
                    Spacer()
                    TextField("Seconds", value: $preferences.idleTimeoutSeconds, format: .number)
                        .frame(width: 80)
                        .multilineTextAlignment(.trailing)
                    Text("seconds")
                        .foregroundStyle(.secondary)
                }

                HStack {
                    Text("Polling Interval")
                    Spacer()
                    TextField("Seconds", value: $preferences.pollingIntervalSeconds, format: .number)
                        .frame(width: 80)
                        .multilineTextAlignment(.trailing)
                    Text("seconds")
                        .foregroundStyle(.secondary)
                }
            }

            // Privacy Settings
            Section("Privacy") {
                Toggle("Blur Window Titles", isOn: $preferences.shouldBlurWindowTitles)
                Toggle("Strip URLs", isOn: $preferences.shouldStripURLs)
                Toggle("Track URLs", isOn: $preferences.shouldTrackURLs)

                VStack(alignment: .leading, spacing: 8) {
                    Text("Excluded Apps")
                        .font(.headline)

                    List {
                        ForEach(Array(preferences.excludedApps.sorted()), id: \.self) { app in
                            HStack {
                                Text(app)
                                Spacer()
                                Button(action: {
                                    preferences.removeExcludedApp(app)
                                }) {
                                    Image(systemName: "trash")
                                        .foregroundColor(.red)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                    .frame(height: 150)

                    HStack {
                        TextField("Add app to exclude...", text: $newExcludedApp)
                            .textFieldStyle(.roundedBorder)

                        Button("Add") {
                            if !newExcludedApp.isEmpty {
                                preferences.addExcludedApp(newExcludedApp)
                                newExcludedApp = ""
                            }
                        }
                        .disabled(newExcludedApp.isEmpty)
                    }
                }
            }

            // Display Settings
            Section("Display") {
                Picker("Date Format", selection: $preferences.dateFormat) {
                    Text("MMM d, yyyy").tag("MMM d, yyyy")
                    Text("MM/dd/yyyy").tag("MM/dd/yyyy")
                    Text("dd/MM/yyyy").tag("dd/MM/yyyy")
                    Text("yyyy-MM-dd").tag("yyyy-MM-dd")
                }

                Toggle("Use 24-Hour Time", isOn: $preferences.use24HourTime)
            }

            // Categories
            Section("Categories") {
                ForEach(categories) { category in
                    HStack {
                        Circle()
                            .fill(category.swiftUIColor)
                            .frame(width: 16, height: 16)

                        Text(category.name)

                        Spacer()

                        if category.isProductive {
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundColor(.green)
                                .help("Productive")
                        }

                        Button(action: {
                            editingCategory = category
                        }) {
                            Image(systemName: "pencil")
                        }
                        .buttonStyle(.plain)

                        // Only allow deleting custom categories
                        if !Category.all.contains(where: { $0.name == category.name }) {
                            Button(action: {
                                deleteCategory(category)
                            }) {
                                Image(systemName: "trash")
                                    .foregroundColor(.red)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.vertical, 4)
                }

                Button(action: {
                    showingAddCategory = true
                }) {
                    HStack {
                        Image(systemName: "plus.circle.fill")
                        Text("Add Custom Category")
                    }
                }
            }

            // Data Management
            Section("Data Management") {
                LabeledContent("Database Location") {
                    Text(Constants.Database.databasePath)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                        .truncationMode(.middle)
                }

                Button("Show Database in Finder") {
                    let url = URL(fileURLWithPath: Constants.Database.databasePath)
                    NSWorkspace.shared.activateFileViewerSelecting([url])
                }

                Divider()

                Button("Clear All Data", role: .destructive) {
                    showingClearDataAlert = true
                }
                .alert("Clear All Data?", isPresented: $showingClearDataAlert) {
                    Button("Cancel", role: .cancel) {}
                    Button("Clear", role: .destructive) {
                        Task {
                            do {
                                try DatabaseService.shared.deleteAllActivities()
                                await appState.refreshData()
                            } catch {
                                print("Failed to clear data: \(error)")
                            }
                        }
                    }
                } message: {
                    Text("This will permanently delete all your tracked activities. This action cannot be undone.")
                }

                Button("Reset to Defaults") {
                    preferences.resetToDefaults()
                }
            }

            // Permissions
            Section("Permissions") {
                LabeledContent("Accessibility") {
                    HStack {
                        if Permissions.shared.hasAccessibilityPermission() {
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundColor(.green)
                            Text("Granted")
                                .foregroundStyle(.secondary)
                        } else {
                            Image(systemName: "xmark.circle.fill")
                                .foregroundColor(.red)
                            Text("Not Granted")
                                .foregroundStyle(.secondary)
                        }
                    }
                }

                LabeledContent("Screen Recording") {
                    HStack {
                        if Permissions.shared.hasScreenRecordingPermission() {
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundColor(.green)
                            Text("Granted")
                                .foregroundStyle(.secondary)
                        } else {
                            Image(systemName: "xmark.circle.fill")
                                .foregroundColor(.red)
                            Text("Not Granted")
                                .foregroundStyle(.secondary)
                        }
                    }
                }

                if preferences.shouldTrackURLs {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("URL Tracking")
                            .font(.headline)

                        Text("URLs are extracted from browser address bars using Accessibility permissions.")
                            .font(.caption)
                            .foregroundColor(.secondary)

                        Button("Test URL Tracking") {
                            testURLTracking()
                        }
                        .buttonStyle(.bordered)
                    }
                    .padding(.vertical, 4)
                }

                Divider()

                if !Permissions.shared.hasAllPermissions() {
                    Button("Request All Permissions") {
                        Permissions.shared.requestAllPermissions()
                    }

                    Button("Open System Settings") {
                        Permissions.shared.openSystemPreferences()
                    }
                }
            }

            // About
            Section("About") {
                LabeledContent("Version") {
                    Text("1.0.0 (MVP)")
                        .foregroundStyle(.secondary)
                }

                LabeledContent("Data Privacy") {
                    Text("All data is stored locally")
                        .foregroundStyle(.secondary)
                }

                Link("Report an Issue", destination: URL(string: "https://github.com/yourusername/lockedin/issues")!)
            }
        }
        .formStyle(.grouped)
        .navigationTitle("Settings")
        .frame(minWidth: 600)
        .onAppear {
            loadCategories()
        }
        .sheet(isPresented: $showingAddCategory) {
            CategoryEditorSheet(isNew: true) { category in
                do {
                    try DatabaseService.shared.addCategory(category)
                    loadCategories()
                } catch {
                    print("Failed to add category: \(error)")
                }
            }
        }
        .sheet(item: $editingCategory) { category in
            CategoryEditorSheet(isNew: false, category: category) { updatedCategory in
                do {
                    try DatabaseService.shared.updateCategory(updatedCategory)
                    loadCategories()
                } catch {
                    print("Failed to update category: \(error)")
                }
            }
        }
        .alert("URL Tracking Test", isPresented: $showingURLTest) {
            Button("OK") { }
        } message: {
            Text(urlTestResult)
        }
    }

    private func loadCategories() {
        do {
            categories = try DatabaseService.shared.getAllCategories()
        } catch {
            print("Failed to load categories: \(error)")
        }
    }

    private func deleteCategory(_ category: Category) {
        do {
            try DatabaseService.shared.deleteCategory(category.name)
            loadCategories()
        } catch {
            print("Failed to delete category: \(error)")
        }
    }

    private func testURLTracking() {
        let appName = NSWorkspace.shared.frontmostApplication?.localizedName ?? "Unknown"

        // Test URL extraction using Accessibility API
        guard let app = NSWorkspace.shared.frontmostApplication else {
            urlTestResult = "Error: Could not get frontmost application"
            showingURLTest = true
            return
        }

        let appRef = AXUIElementCreateApplication(app.processIdentifier)
        var value: AnyObject?

        // Get the focused window
        guard AXUIElementCopyAttributeValue(appRef, kAXFocusedWindowAttribute as CFString, &value) == .success,
              let window = value else {
            urlTestResult = "Error: Could not access window.\n\nMake sure Accessibility permission is granted."
            showingURLTest = true
            return
        }

        // Search for the address bar
        let possibleRoles = [kAXTextFieldRole as String, "AXTextField"]
        let possibleIdentifiers = ["address", "url", "location", "search", "Address and search bar", "Smart Search Field"]

        if let urlField = findURLField(in: window as! AXUIElement, roles: possibleRoles, identifiers: possibleIdentifiers) {
            var urlValue: AnyObject?
            if AXUIElementCopyAttributeValue(urlField, kAXValueAttribute as CFString, &urlValue) == .success,
               let url = urlValue as? String, !url.isEmpty {
                urlTestResult = "✅ Success! Captured URL:\n\(url)\n\nFrom: \(appName)\n\nMethod: Accessibility API (no browser permissions needed)"
            } else {
                urlTestResult = "Found address bar but couldn't read value.\n\nApp: \(appName)"
            }
        } else {
            urlTestResult = "Could not find address bar.\n\nApp: \(appName)\n\nThis might not be a browser, or the browser's UI structure is different than expected."
        }

        showingURLTest = true
    }

    private func findURLField(in element: AXUIElement, roles: [String], identifiers: [String]) -> AXUIElement? {
        var roleValue: AnyObject?
        if AXUIElementCopyAttributeValue(element, kAXRoleAttribute as CFString, &roleValue) == .success,
           let role = roleValue as? String, roles.contains(role) {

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
}

// MARK: - Category Editor Sheet

struct CategoryEditorSheet: View {
    @Environment(\.dismiss) private var dismiss

    let isNew: Bool
    let onSave: (Category) -> Void

    @State private var categoryName: String
    @State private var categoryColor: Color
    @State private var isProductive: Bool

    init(isNew: Bool, category: Category? = nil, onSave: @escaping (Category) -> Void) {
        self.isNew = isNew
        self.onSave = onSave

        if let category = category {
            self._categoryName = State(initialValue: category.name)
            self._categoryColor = State(initialValue: category.swiftUIColor)
            self._isProductive = State(initialValue: category.isProductive)
        } else {
            self._categoryName = State(initialValue: "")
            self._categoryColor = State(initialValue: .blue)
            self._isProductive = State(initialValue: false)
        }
    }

    var body: some View {
        VStack(spacing: 20) {
            Text(isNew ? "Add Category" : "Edit Category")
                .font(.title2)
                .fontWeight(.bold)

            Form {
                if isNew {
                    TextField("Category Name", text: $categoryName)
                        .textFieldStyle(.roundedBorder)
                } else {
                    LabeledContent("Name") {
                        Text(categoryName)
                            .foregroundStyle(.secondary)
                    }
                }

                LabeledContent("Color") {
                    ColorPicker("", selection: $categoryColor, supportsOpacity: false)
                }

                Toggle("Mark as Productive", isOn: $isProductive)
            }
            .formStyle(.grouped)

            HStack {
                Button("Cancel") {
                    dismiss()
                }
                .keyboardShortcut(.cancelAction)

                Spacer()

                Button(isNew ? "Add" : "Save") {
                    let hexColor = categoryColor.toHex() ?? "#3498DB"
                    let category = Category(
                        id: categoryName,
                        name: categoryName,
                        color: hexColor,
                        isProductive: isProductive
                    )
                    onSave(category)
                    dismiss()
                }
                .keyboardShortcut(.defaultAction)
                .disabled(isNew && categoryName.isEmpty)
            }
        }
        .padding()
        .frame(width: 400, height: 300)
    }
}

#Preview {
    SettingsView()
        .environment(AppState.shared)
}

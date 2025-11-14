//
//  Permissions.swift
//  LockedIn
//
//  Created by Vasco de Graaff on 11/14/25.
//

import Foundation
import AppKit
import ApplicationServices

class Permissions {
    static let shared = Permissions()

    private init() {}

    // MARK: - Permission Checking

    /// Check if we have accessibility permissions
    func hasAccessibilityPermission() -> Bool {
        let options = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: false]
        return AXIsProcessTrustedWithOptions(options as CFDictionary)
    }

    /// Check if we have screen recording permission
    func hasScreenRecordingPermission() -> Bool {
        // Screen recording permission is needed to capture window titles
        // On macOS 10.15+, this is automatically checked when we try to access window info
        if #available(macOS 10.15, *) {
            return CGPreflightScreenCaptureAccess()
        }
        return true
    }

    /// Check if all required permissions are granted
    func hasAllPermissions() -> Bool {
        return hasAccessibilityPermission() && hasScreenRecordingPermission()
    }

    // MARK: - Permission Requesting

    /// Request accessibility permission
    /// This will show system dialog if not already granted
    func requestAccessibilityPermission() {
        let options = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true]
        _ = AXIsProcessTrustedWithOptions(options as CFDictionary)
    }

    /// Request screen recording permission
    /// This will show system dialog if not already granted
    func requestScreenRecordingPermission() {
        if #available(macOS 10.15, *) {
            CGRequestScreenCaptureAccess()
        }
    }


    /// Request all permissions
    func requestAllPermissions() {
        if !hasAccessibilityPermission() {
            requestAccessibilityPermission()
        }

        if !hasScreenRecordingPermission() {
            requestScreenRecordingPermission()
        }
    }

    // MARK: - Permission Alerts

    /// Show alert explaining why we need permissions
    func showPermissionAlert() {
        let alert = NSAlert()
        alert.messageText = "Permissions Required"
        alert.informativeText = """
        LockedIn needs the following permissions to track your activity:

        • Accessibility Access: To monitor active applications
        • Screen Recording: To capture window titles

        Your data stays completely private on your device.
        No information is ever sent to the internet.

        Click 'Open Settings' to grant permissions.
        """
        alert.alertStyle = .informational
        alert.addButton(withTitle: "Open Settings")
        alert.addButton(withTitle: "Later")

        let response = alert.runModal()

        if response == .alertFirstButtonReturn {
            openSystemPreferences()
        }
    }

    /// Open System Preferences to the relevant permission settings
    func openSystemPreferences() {
        if #available(macOS 13.0, *) {
            // macOS Ventura and later
            if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") {
                NSWorkspace.shared.open(url)
            }
        } else {
            // Earlier macOS versions
            let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")!
            NSWorkspace.shared.open(url)
        }
    }

    // MARK: - Permission Monitoring

    /// Start monitoring for permission changes
    /// Calls the completion handler when permissions change
    func monitorPermissions(onChange: @escaping (Bool) -> Void) {
        Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { _ in
            let hasPermissions = self.hasAllPermissions()
            onChange(hasPermissions)
        }
    }
}

//
//  LaunchAtLoginManager.swift
//  MyNotch
//

import Defaults
import Foundation
import ServiceManagement

/// Registers the app as a login item with `SMAppService.mainApp` (on by default).
@MainActor
final class LaunchAtLoginManager: ObservableObject {
    static let shared = LaunchAtLoginManager()

    @Published private(set) var isEnabled: Bool = false
    @Published private(set) var lastError: String?

    private init() { refresh() }

    func refresh() {
        isEnabled = SMAppService.mainApp.status == .enabled
    }

    /// Call once at launch: enables the login item the first time the app runs,
    /// then respects whatever the user chose afterwards.
    func applyDefaultOnFirstLaunch() {
        if Defaults[.launchAtLoginConfigured] == false {
            Defaults[.launchAtLoginConfigured] = true
            setEnabled(true)
        } else {
            refresh()
        }
    }

    func setEnabled(_ enable: Bool) {
        let service = SMAppService.mainApp
        do {
            if enable {
                if service.status != .enabled { try service.register() }
            } else if service.status == .enabled || service.status == .requiresApproval {
                try service.unregister()
            }
            lastError = nil
            NSLog("[MyNotch] launch at login \(enable ? "enabled" : "disabled"), status=\(service.status.rawValue)")
        } catch {
            lastError = error.localizedDescription
            NSLog("[MyNotch] launch at login failed: \(error.localizedDescription)")
        }
        refresh()
    }
}

extension Defaults.Keys {
    static let launchAtLoginConfigured = Key<Bool>("myNotch.launchAtLoginConfigured", default: false)
}

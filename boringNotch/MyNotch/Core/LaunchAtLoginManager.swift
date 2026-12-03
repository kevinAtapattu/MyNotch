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
        let status = SMAppService.mainApp.status
        isEnabled = status == .enabled
        writeStatusFile(status)
    }

    /// Plain-text snapshot (Application Support/MyNotch/status.txt) so the state can be checked without a UI.
    private func writeStatusFile(_ status: SMAppService.Status) {
        let names: [SMAppService.Status: String] = [
            .notRegistered: "notRegistered", .enabled: "enabled",
            .requiresApproval: "requiresApproval", .notFound: "notFound",
        ]
        let dir = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("MyNotch", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let text = "launchAtLogin=\(names[status] ?? "unknown")\nbundle=\(Bundle.main.bundlePath)\nupdated=\(Date())\n"
        try? text.write(to: dir.appendingPathComponent("status.txt"), atomically: true, encoding: .utf8)
    }

    /// Call once at launch: enables the login item the first time the app runs,
    /// then respects whatever the user chose afterwards.
    func applyDefaultOnFirstLaunch() {
        if Defaults[.launchAtLoginConfigured] == false {
            Defaults[.launchAtLoginConfigured] = true
            setEnabled(true)
        } else {
            // Re-register so the login item points at this bundle (e.g. after moving to /Applications).
            if SMAppService.mainApp.status == .enabled { try? SMAppService.mainApp.register() }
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

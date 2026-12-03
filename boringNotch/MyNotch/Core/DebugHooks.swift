//
//  DebugHooks.swift
//  MyNotch
//
//  DEBUG-only: lets scripts drive the notch for screenshots/tests, e.g.
//    swift/osascript: DistributedNotificationCenter name "com.mynotch.debug", userInfo ["cmd": "open"]
//  Commands: open, close, tab:<home|shelf|timer|clipboard|notes>
//

import AppKit

#if DEBUG
extension String {
    func appendLine(to url: URL) throws {
        if let h = try? FileHandle(forWritingTo: url) { h.seekToEndOfFile(); h.write(Data(utf8)); try h.close() }
        else { try write(to: url, atomically: true, encoding: .utf8) }
    }
}

@MainActor
enum DebugHooks {
    static func install() {
        try? "installed\n".appendLine(to: FileManager.default.temporaryDirectory.appendingPathComponent("mynotch-debug.log"))
        DistributedNotificationCenter.default().addObserver(
            forName: Notification.Name("com.mynotch.debug"), object: nil, queue: .main
        ) { note in
            let cmd = (note.userInfo?["cmd"] as? String) ?? (note.object as? String) ?? ""
            Task { @MainActor in handle(cmd) }
        }
    }

    private static func handle(_ cmd: String) {
        guard let vm = AppDelegate.shared?.vm else { return }
        NSLog("[MyNotch] debug cmd: \(cmd)")
        try? "\(Date()) cmd=\(cmd)\n".appendLine(to: FileManager.default.temporaryDirectory.appendingPathComponent("mynotch-debug.log"))
        switch cmd {
        case "open": vm.open()
        case "close": vm.close()
        case "unhide": vm.hideOnClosed = false
        case "skip-onboarding":
            BoringViewCoordinator.shared.firstLaunch = false
            BoringViewCoordinator.shared.helloAnimationRunning = false
            NSApp.windows.filter { $0.identifier?.rawValue == "OnboardingWindow" }.forEach { $0.close() }
        case "dl:status": try? "\(DownloadMonitor.shared.diagnostics())\n".appendLine(to: FileManager.default.temporaryDirectory.appendingPathComponent("mynotch-debug.log"))
        case "demo:lowbattery": BatteryAlertManager.shared.previewLowBattery()
        case "demo:activity":
            ActivityCenter.shared.post(NotchActivity(id: "demo", icon: "airpodspro", tint: .blue, title: "AirPods", subtitle: "82%", priority: 70), duration: 20)
        default:
            if cmd.hasPrefix("tab:") {
                let name = String(cmd.dropFirst(4))
                let map: [String: NotchViews] = ["home": .home, "shelf": .shelf, "timer": .timer, "clipboard": .clipboard, "notes": .notes]
                if let v = map[name] { BoringViewCoordinator.shared.currentView = v }
            } else if cmd == "timer:start" {
                TimerManager.shared.start()
            }
        }
    }
}
#endif

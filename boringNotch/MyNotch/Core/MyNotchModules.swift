//
//  MyNotchModules.swift
//  MyNotch
//
//  Starts the background monitors of the MyNotch modules. Each module checks its own
//  Settings toggle, so turning one off takes effect without a restart.
//

import Foundation

@MainActor
enum MyNotchModules {
    static func startAll() {
        ClipboardManager.shared.start()
        BatteryAlertManager.shared.start()
        BluetoothMonitor.shared.start()
        DownloadMonitor.shared.start()
        FocusMonitor.shared.start()
        #if DEBUG
        DebugHooks.install()
        #endif
    }
}

//
//  MyNotchSettingsView.swift
//  MyNotch
//

import Defaults
import SwiftUI

struct MyNotchSettings: View {
    @ObservedObject var launchAtLogin = LaunchAtLoginManager.shared
    @Default(.myLowBatteryThreshold) var lowBatteryThreshold

    var body: some View {
        Form {
            Section {
                Defaults.Toggle(key: .myTimerEnabled) { Text("Timer & stopwatch") }
                Defaults.Toggle(key: .myClipboardEnabled) { Text("Clipboard history") }
                Defaults.Toggle(key: .myNotesEnabled) { Text("Quick notes") }
            } header: {
                Text("Tabs in the expanded notch")
            }

            Section {
                Defaults.Toggle(key: .myBatteryAlertsEnabled) { Text("Low battery alert") }
                Stepper("Alert at \(lowBatteryThreshold)%", value: $lowBatteryThreshold, in: 5...50, step: 5)
                    .disabled(!Defaults[.myBatteryAlertsEnabled])
                Defaults.Toggle(key: .myBluetoothEnabled) { Text("Bluetooth device connections") }
                Defaults.Toggle(key: .myDownloadsEnabled) { Text("Download progress (~/Downloads)") }
                Defaults.Toggle(key: .myFocusEnabled) { Text("Focus / Do Not Disturb indicator") }
            } header: {
                Text("Live activities")
            } footer: {
                Text("Live activities appear in the closed notch. The first Bluetooth and Focus use asks macOS for permission.")
            }

            Section {
                Defaults.Toggle(key: .myHapticsEnabled) { Text("Trackpad haptics") }
            } header: {
                Text("Feel")
            }
        }
        .accentColor(.effectiveAccent)
        .navigationTitle("MyNotch")
    }
}

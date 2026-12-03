//
//  BatteryAlertManager.swift
//  MyNotch
//
//  Low-battery alert and charger live activity on top of BatteryStatusViewModel.
//  (Connect/disconnect banner animation already comes from upstream's battery notification.)
//

import AppKit
import Combine
import Defaults
import SwiftUI

@MainActor
final class BatteryAlertManager {
    static let shared = BatteryAlertManager()

    private var cancellables = Set<AnyCancellable>()
    private var alertedThisDischarge = false
    private var started = false

    func start() {
        guard !started else { return }
        started = true
        let battery = BatteryStatusViewModel.shared

        battery.$levelBattery
            .combineLatest(battery.$isPluggedIn)
            .removeDuplicates { $0.0 == $1.0 && $0.1 == $1.1 }
            .receive(on: RunLoop.main)
            .sink { [weak self] level, plugged in self?.evaluate(level: level, pluggedIn: plugged) }
            .store(in: &cancellables)

        battery.$isPluggedIn
            .dropFirst()
            .removeDuplicates()
            .receive(on: RunLoop.main)
            .sink { plugged in
                MyHaptics.tap(.levelChange)
                if !plugged { ActivityCenter.shared.remove(id: "battery.charging") }
            }
            .store(in: &cancellables)

        battery.$isCharging
            .removeDuplicates()
            .receive(on: RunLoop.main)
            .sink { [weak self] charging in self?.chargingChanged(charging, battery: battery) }
            .store(in: &cancellables)
    }

    private func chargingChanged(_ charging: Bool, battery: BatteryStatusViewModel) {
        guard Defaults[.myBatteryAlertsEnabled] else { return }
        if charging {
            ActivityCenter.shared.remove(id: "battery.low")
            ActivityCenter.shared.post(
                NotchActivity(id: "battery.charging", icon: "bolt.fill", tint: .green,
                              title: "\(Int(battery.levelBattery))%", subtitle: "Charging",
                              progress: Double(battery.levelBattery) / 100, priority: 60),
                duration: 4)
        }
    }

    func evaluate(level: Float, pluggedIn: Bool) {
        guard Defaults[.myBatteryAlertsEnabled] else { return }
        let threshold = Float(Defaults[.myLowBatteryThreshold])
        if pluggedIn {
            alertedThisDischarge = false
            ActivityCenter.shared.remove(id: "battery.low")
            return
        }
        if level <= threshold {
            if !alertedThisDischarge {
                alertedThisDischarge = true
                MyHaptics.tap(.levelChange)
                NSSound(named: "Funk")?.play()
            }
            ActivityCenter.shared.post(
                NotchActivity(id: "battery.low", icon: "battery.25percent", tint: .red,
                              title: "\(Int(level))%", subtitle: "Low battery",
                              progress: Double(level) / 100, priority: 85),
                duration: alertedThisDischarge ? 12 : nil)
        } else if level > threshold + 2 {
            alertedThisDischarge = false
        }
    }

    /// Used by the debug hook to preview the alert.
    func previewLowBattery() {
        ActivityCenter.shared.post(
            NotchActivity(id: "battery.low", icon: "battery.25percent", tint: .red,
                          title: "\(Defaults[.myLowBatteryThreshold])%", subtitle: "Low battery",
                          progress: 0.2, priority: 85), duration: 20)
    }
}

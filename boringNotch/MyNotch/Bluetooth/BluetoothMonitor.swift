//
//  BluetoothMonitor.swift
//  MyNotch
//
//  Shows connect events for Bluetooth audio devices (AirPods, headphones, ...) in the notch.
//  Uses IOBluetooth connect notifications; battery comes from `system_profiler` when available.
//

import AppKit
import Defaults
import IOBluetooth
import SwiftUI

@MainActor
final class BluetoothMonitor: NSObject {
    static let shared = BluetoothMonitor()

    private var connectNotification: IOBluetoothUserNotification?
    private var disconnectNotifications: [String: IOBluetoothUserNotification] = [:]
    private var started = false
    private var startedAt = Date()

    func start() {
        guard !started else { return }
        started = true
        startedAt = Date()
        connectNotification = IOBluetoothDevice.register(
            forConnectNotifications: self, selector: #selector(deviceConnected(_:device:)))
        // Devices already connected at launch: only watch for their disconnect.
        for case let device as IOBluetoothDevice in IOBluetoothDevice.pairedDevices() ?? [] where device.isConnected() {
            watchDisconnect(device)
        }
    }

    @objc private func deviceConnected(_ note: IOBluetoothUserNotification, device: IOBluetoothDevice) {
        watchDisconnect(device)
        // Ignore the burst of notifications for devices that were already connected at launch.
        guard Date().timeIntervalSince(startedAt) > 3, Defaults[.myBluetoothEnabled] else { return }
        let name = device.name ?? "Bluetooth device"
        let address = device.addressString ?? ""
        let icon = Self.symbol(for: name, device: device)
        MyHaptics.tap(.levelChange)
        ActivityCenter.shared.post(
            NotchActivity(id: "bt.\(address)", icon: icon, tint: .blue, title: Self.shortName(name),
                          subtitle: "Connected", priority: 70), duration: 5)

        Task.detached {
            let levels = await Self.batteryLevels(name: name)
            await MainActor.run {
                guard let levels else { return }
                ActivityCenter.shared.post(
                    NotchActivity(id: "bt.\(address)", icon: icon, tint: .blue, title: Self.shortName(name),
                                  subtitle: levels.summary, progress: levels.primary.map { Double($0) / 100 },
                                  priority: 70), duration: 5)
            }
        }
    }

    private func watchDisconnect(_ device: IOBluetoothDevice) {
        guard let address = device.addressString, disconnectNotifications[address] == nil else { return }
        disconnectNotifications[address] = device.register(
            forDisconnectNotification: self, selector: #selector(deviceDisconnected(_:device:)))
    }

    @objc private func deviceDisconnected(_ note: IOBluetoothUserNotification, device: IOBluetoothDevice) {
        if let address = device.addressString {
            disconnectNotifications[address]?.unregister()
            disconnectNotifications[address] = nil
            ActivityCenter.shared.remove(id: "bt.\(address)")
        }
        guard Defaults[.myBluetoothEnabled] else { return }
        ActivityCenter.shared.post(
            NotchActivity(id: "bt.off.\(device.addressString ?? "")", icon: "bolt.horizontal.circle", tint: .gray,
                          title: Self.shortName(device.name ?? "Device"), subtitle: "Disconnected", priority: 40),
            duration: 3)
    }

    nonisolated static func shortName(_ name: String) -> String {
        name.count > 12 ? String(name.prefix(11)) + "…" : name
    }

    static func symbol(for name: String, device: IOBluetoothDevice) -> String {
        let lower = name.lowercased()
        if lower.contains("airpods pro") { return "airpodspro" }
        if lower.contains("airpods max") { return "airpodsmax" }
        if lower.contains("airpods") { return "airpods" }
        if lower.contains("keyboard") { return "keyboard" }
        if lower.contains("mouse") || lower.contains("trackpad") { return "computermouse" }
        if lower.contains("buds") || lower.contains("headphone") || lower.contains("beats") { return "headphones" }
        return "dot.radiowaves.left.and.right"
    }

    struct Levels {
        var left: Int?, right: Int?, caseLevel: Int?, main: Int?
        var primary: Int? { main ?? [left, right].compactMap { $0 }.min() }
        var summary: String {
            if let main { return "\(main)%" }
            var parts: [String] = []
            if let left { parts.append("L \(left)%") }
            if let right { parts.append("R \(right)%") }
            return parts.joined(separator: " ")
        }
    }

    /// Reads battery levels from system_profiler's JSON. Returns nil if unavailable (e.g. sandbox denies it).
    nonisolated static func batteryLevels(name: String) async -> Levels? {
        // Battery info shows up a moment after the connection is established.
        try? await Task.sleep(for: .seconds(2))
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/sbin/system_profiler")
        process.arguments = ["SPBluetoothDataType", "-json"]
        let pipe = Pipe()
        process.standardOutput = pipe
        process.standardError = FileHandle.nullDevice
        do { try process.run() } catch { return nil }
        let data = pipe.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit()
        guard let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let sections = root["SPBluetoothDataType"] as? [[String: Any]],
              let connected = sections.first?["device_connected"] as? [[String: Any]]
        else { return nil }
        func percent(_ value: Any?) -> Int? {
            guard let s = value as? String else { return nil }
            return Int(s.trimmingCharacters(in: CharacterSet(charactersIn: "% ")))
        }
        for entry in connected {
            guard let props = entry[name] as? [String: Any] else { continue }
            let levels = Levels(left: percent(props["device_batteryLevelLeft"]),
                                right: percent(props["device_batteryLevelRight"]),
                                caseLevel: percent(props["device_batteryLevelCase"]),
                                main: percent(props["device_batteryLevelMain"]))
            return levels.primary == nil ? nil : levels
        }
        return nil
    }
}

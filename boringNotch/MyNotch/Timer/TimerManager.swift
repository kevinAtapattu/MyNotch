//
//  TimerManager.swift
//  MyNotch
//
//  Countdown timer + stopwatch. Shows its state in the collapsed notch and chimes when done.
//

import AppKit
import Defaults
import SwiftUI

@MainActor
final class TimerManager: ObservableObject {
    static let shared = TimerManager()

    enum Mode: String, CaseIterable, Identifiable {
        case timer = "Timer"
        case stopwatch = "Stopwatch"
        var id: String { rawValue }
    }

    @Published var mode: Mode = .timer
    @Published private(set) var isRunning = false
    @Published private(set) var finished = false
    /// Length of the countdown that is configured or running, in seconds.
    @Published var duration: TimeInterval = 5 * 60
    /// Seconds left (timer) or seconds elapsed (stopwatch). Refreshed by the ticker.
    @Published private(set) var display: TimeInterval = 5 * 60

    private var endDate: Date?
    private var startDate: Date?
    private var accumulated: TimeInterval = 0
    private var ticker: Task<Void, Never>?

    private let activityID = "timer"

    private init() {}

    var progress: Double {
        guard mode == .timer, duration > 0 else { return 0 }
        return 1 - display / duration
    }

    var isIdle: Bool { !isRunning && !finished && (mode == .timer ? display == duration : display == 0) }

    func formatted(_ t: TimeInterval) -> String {
        let total = Int(mode == .timer ? ceil(max(0, t)) : floor(max(0, t)))
        let h = total / 3600, m = (total % 3600) / 60, s = total % 60
        return h > 0 ? String(format: "%d:%02d:%02d", h, m, s) : String(format: "%d:%02d", m, s)
    }

    // MARK: Controls

    func setMode(_ newMode: Mode) {
        guard newMode != mode else { return }
        reset()
        mode = newMode
        display = newMode == .timer ? duration : 0
    }

    func setDuration(_ seconds: TimeInterval) {
        duration = max(1, seconds)
        if mode == .timer, !isRunning {
            finished = false
            display = duration
            accumulated = 0
        }
    }

    func adjust(by seconds: TimeInterval) {
        guard mode == .timer, !isRunning else { return }
        setDuration(duration + seconds)
    }

    func startPause() {
        MyHaptics.tap(.levelChange)
        if isRunning { pause() } else { start() }
    }

    func start() {
        guard !isRunning else { return }
        finished = false
        ActivityCenter.shared.remove(id: activityID)
        if mode == .timer {
            if display <= 0 { display = duration }
            endDate = Date().addingTimeInterval(display)
        } else {
            startDate = Date()
        }
        isRunning = true
        startTicker()
        tick()
    }

    func pause() {
        guard isRunning else { return }
        tick()
        if mode == .stopwatch { accumulated = display }
        isRunning = false
        ticker?.cancel()
        publishActivity()
    }

    func reset() {
        isRunning = false
        finished = false
        ticker?.cancel()
        endDate = nil
        startDate = nil
        accumulated = 0
        display = mode == .timer ? duration : 0
        ActivityCenter.shared.remove(id: activityID)
    }

    // MARK: Ticking

    private func startTicker() {
        ticker?.cancel()
        ticker = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: .milliseconds(250))
                self?.tick()
            }
        }
    }

    private func tick() {
        guard isRunning else { return }
        switch mode {
        case .timer:
            let remaining = max(0, (endDate ?? Date()).timeIntervalSinceNow)
            if Int(ceil(remaining)) != Int(ceil(display)) || remaining == 0 { display = remaining }
            if remaining <= 0 { complete(); return }
        case .stopwatch:
            let value = accumulated + Date().timeIntervalSince(startDate ?? Date())
            if Int(value) != Int(display) { display = value }
        }
        publishActivity()
    }

    private func complete() {
        isRunning = false
        finished = true
        ticker?.cancel()
        display = 0
        MyHaptics.tap(.levelChange)
        chime()
        ActivityCenter.shared.post(
            NotchActivity(id: activityID, icon: "bell.fill", tint: .orange, title: "Time's up",
                          subtitle: formatted(duration), progress: 1, priority: 90),
            duration: 10)
    }

    private func chime() {
        Task { @MainActor in
            for _ in 0..<3 {
                (NSSound(named: "Glass") ?? NSSound(named: "Ping"))?.play()
                try? await Task.sleep(for: .milliseconds(900))
            }
        }
    }

    private func publishActivity() {
        guard Defaults[.myTimerEnabled] else { return }
        let running = isRunning
        ActivityCenter.shared.post(
            NotchActivity(
                id: activityID,
                icon: mode == .timer ? "timer" : "stopwatch",
                tint: running ? .orange : .gray,
                title: formatted(display),
                subtitle: running ? nil : "Paused",
                progress: mode == .timer ? progress : nil,
                priority: 50))
    }
}

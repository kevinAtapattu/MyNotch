//
//  FocusMonitor.swift
//  MyNotch
//
//  Shows a moon in the closed notch while a Focus (Do Not Disturb, ...) is on.
//  Uses the public INFocusStatusCenter API, which needs the user's permission and only
//  reports on/off (not which Focus).
//

import Defaults
import Intents
import SwiftUI

@MainActor
final class FocusMonitor {
    static let shared = FocusMonitor()
    private var task: Task<Void, Never>?
    private var requested = false
    private let id = "focus"

    func start() {
        guard task == nil else { return }
        task = Task { [weak self] in
            while !Task.isCancelled {
                self?.poll()
                try? await Task.sleep(for: .seconds(3))
            }
        }
    }

    private func poll() {
        guard Defaults[.myFocusEnabled] else {
            ActivityCenter.shared.remove(id: id)
            return
        }
        let center = INFocusStatusCenter.default
        switch center.authorizationStatus {
        case .notDetermined:
            if !requested {
                requested = true
                center.requestAuthorization { status in
                    NSLog("[MyNotch] focus authorization: \(status.rawValue)")
                }
            }
        case .authorized:
            if center.focusStatus.isFocused == true {
                ActivityCenter.shared.post(
                    NotchActivity(id: id, icon: "moon.fill", tint: .indigo, title: "Focus", priority: 20))
            } else {
                ActivityCenter.shared.remove(id: id)
            }
        default:
            ActivityCenter.shared.remove(id: id)
        }
    }
}

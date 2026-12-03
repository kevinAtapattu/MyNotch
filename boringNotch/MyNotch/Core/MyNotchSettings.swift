//
//  MyNotchSettings.swift
//  MyNotch
//

import AppKit
import Defaults
import SwiftUI

extension Defaults.Keys {
    static let myTimerEnabled = Key<Bool>("myNotch.timerEnabled", default: true)
    static let myClipboardEnabled = Key<Bool>("myNotch.clipboardEnabled", default: true)
    static let myNotesEnabled = Key<Bool>("myNotch.notesEnabled", default: true)
    static let myBatteryAlertsEnabled = Key<Bool>("myNotch.batteryAlertsEnabled", default: true)
    static let myLowBatteryThreshold = Key<Int>("myNotch.lowBatteryThreshold", default: 20)
    static let myBluetoothEnabled = Key<Bool>("myNotch.bluetoothEnabled", default: true)
    static let myDownloadsEnabled = Key<Bool>("myNotch.downloadsEnabled", default: true)
    static let myFocusEnabled = Key<Bool>("myNotch.focusEnabled", default: false)
    static let myHapticsEnabled = Key<Bool>("myNotch.hapticsEnabled", default: true)
}

enum MyHaptics {
    static func tap(_ pattern: NSHapticFeedbackManager.FeedbackPattern = .alignment) {
        guard Defaults[.myHapticsEnabled] else { return }
        NSHapticFeedbackManager.defaultPerformer.perform(pattern, performanceTime: .now)
    }
}

/// Extra notch tabs contributed by MyNotch modules.
enum MyTab: CaseIterable {
    case timer, clipboard, notes

    var view: NotchViews {
        switch self {
        case .timer: return .timer
        case .clipboard: return .clipboard
        case .notes: return .notes
        }
    }
    var label: String {
        switch self {
        case .timer: return "Timer"
        case .clipboard: return "Clipboard"
        case .notes: return "Notes"
        }
    }
    var icon: String {
        switch self {
        case .timer: return "timer"
        case .clipboard: return "doc.on.clipboard"
        case .notes: return "note.text"
        }
    }
    var isEnabled: Bool {
        switch self {
        case .timer: return Defaults[.myTimerEnabled]
        case .clipboard: return Defaults[.myClipboardEnabled]
        case .notes: return Defaults[.myNotesEnabled]
        }
    }
}

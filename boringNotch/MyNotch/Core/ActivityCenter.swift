//
//  ActivityCenter.swift
//  MyNotch
//
//  Central queue for live activities shown in the collapsed notch.
//

import Defaults
import SwiftUI

struct NotchActivity: Identifiable, Equatable {
    /// Posting an activity with an existing id replaces it.
    let id: String
    var icon: String
    var tint: Color = .white
    var title: String
    var subtitle: String? = nil
    /// 0...1, shown as a ring around the icon when set.
    var progress: Double? = nil
    /// Higher wins when several are active.
    var priority: Int = 0
    /// nil = stays until removed.
    var expiresAt: Date? = nil
}

@MainActor
final class ActivityCenter: ObservableObject {
    static let shared = ActivityCenter()

    @Published private(set) var activities: [NotchActivity] = []
    private var expiryTasks: [String: Task<Void, Never>] = [:]

    var displayed: NotchActivity? {
        activities.max { a, b in a.priority < b.priority }
    }

    func post(_ activity: NotchActivity, duration: TimeInterval? = nil) {
        var activity = activity
        if let duration { activity.expiresAt = Date().addingTimeInterval(duration) }

        withAnimation(.spring(response: 0.42, dampingFraction: 0.8)) {
            if let index = activities.firstIndex(where: { $0.id == activity.id }) {
                if activities[index] != activity { activities[index] = activity }
            } else {
                activities.append(activity)
            }
        }

        expiryTasks[activity.id]?.cancel()
        expiryTasks[activity.id] = nil
        if let expiry = activity.expiresAt {
            let id = activity.id
            expiryTasks[id] = Task { [weak self] in
                try? await Task.sleep(for: .seconds(max(0, expiry.timeIntervalSinceNow)))
                guard !Task.isCancelled else { return }
                self?.remove(id: id)
            }
        }
    }

    func remove(id: String) {
        expiryTasks[id]?.cancel()
        expiryTasks[id] = nil
        guard activities.contains(where: { $0.id == id }) else { return }
        withAnimation(.spring(response: 0.45, dampingFraction: 1.0)) {
            activities.removeAll { $0.id == id }
        }
    }

    func isActive(id: String) -> Bool { activities.contains { $0.id == id } }
}

/// Width of each side of the collapsed live-activity strip.
let myActivitySideWidth: CGFloat = 78

struct MyActivityStrip: View {
    @EnvironmentObject var vm: BoringViewModel
    let activity: NotchActivity

    var body: some View {
        let height = vm.effectiveClosedNotchHeight
        HStack(spacing: 0) {
            HStack(spacing: 6) {
                ZStack {
                    if let progress = activity.progress {
                        Circle().stroke(activity.tint.opacity(0.25), lineWidth: 2)
                        Circle()
                            .trim(from: 0, to: max(0.02, min(1, progress)))
                            .stroke(activity.tint, style: StrokeStyle(lineWidth: 2, lineCap: .round))
                            .rotationEffect(.degrees(-90))
                    }
                    Image(systemName: activity.icon)
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(activity.tint)
                        .symbolRenderingMode(.hierarchical)
                }
                .frame(width: max(0, height - 12), height: max(0, height - 12))
            }
            .frame(width: myActivitySideWidth, alignment: .trailing)
            .padding(.trailing, 4)

            Rectangle().fill(.black).frame(width: vm.closedNotchSize.width - 8)

            VStack(alignment: .leading, spacing: 0) {
                Text(activity.title)
                    .font(.system(size: 12, weight: .semibold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(.white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                if let subtitle = activity.subtitle {
                    Text(subtitle)
                        .font(.system(size: 8, weight: .medium))
                        .foregroundStyle(.gray)
                        .lineLimit(1)
                }
            }
            .frame(width: myActivitySideWidth, alignment: .leading)
            .padding(.leading, 4)
        }
        .frame(height: height, alignment: .center)
        .transition(.opacity)
    }
}

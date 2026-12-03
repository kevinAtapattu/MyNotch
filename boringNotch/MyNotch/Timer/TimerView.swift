//
//  TimerView.swift
//  MyNotch
//

import SwiftUI

struct TimerView: View {
    @ObservedObject var timer = TimerManager.shared

    private let presets: [(String, TimeInterval)] = [
        ("1m", 60), ("5m", 300), ("10m", 600), ("25m", 1500), ("1h", 3600),
    ]

    var body: some View {
        HStack(spacing: 22) {
            VStack(alignment: .leading, spacing: 8) {
                Picker("", selection: Binding(get: { timer.mode }, set: { timer.setMode($0) })) {
                    ForEach(TimerManager.Mode.allCases) { Text($0.rawValue).tag($0) }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .frame(width: 190)
                .disabled(timer.isRunning)

                HStack(spacing: 10) {
                    if timer.mode == .timer && !timer.isRunning {
                        stepButton("minus", -60)
                    }
                    Text(timer.formatted(timer.display))
                        .font(.system(size: 44, weight: .semibold, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(timer.finished ? .orange : .white)
                        .contentTransition(.numericText())
                        .minimumScaleFactor(0.6)
                        .lineLimit(1)
                    if timer.mode == .timer && !timer.isRunning {
                        stepButton("plus", 60)
                    }
                }
            }

            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 10) {
                    roundButton(timer.isRunning ? "pause.fill" : "play.fill", tint: .orange) {
                        timer.startPause()
                    }
                    roundButton("arrow.counterclockwise", tint: .gray) {
                        MyHaptics.tap()
                        timer.reset()
                    }
                    .disabled(timer.isIdle)
                }
                if timer.mode == .timer {
                    HStack(spacing: 6) {
                        ForEach(presets, id: \.0) { preset in
                            Button(preset.0) {
                                MyHaptics.tap()
                                timer.setDuration(preset.1)
                            }
                            .buttonStyle(.plain)
                            .font(.system(size: 11, weight: .medium, design: .rounded))
                            .padding(.horizontal, 8).padding(.vertical, 4)
                            .background(Capsule().fill(timer.duration == preset.1 ? Color.orange.opacity(0.35) : Color.white.opacity(0.1)))
                            .foregroundStyle(.white)
                            .disabled(timer.isRunning)
                        }
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func roundButton(_ symbol: String, tint: Color, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 16, weight: .semibold))
                .frame(width: 40, height: 40)
                .background(Circle().fill(tint.opacity(0.28)))
                .foregroundStyle(tint == .gray ? Color.white : tint)
        }
        .buttonStyle(.plain)
    }

    private func stepButton(_ symbol: String, _ delta: TimeInterval) -> some View {
        Button { MyHaptics.tap(); timer.adjust(by: delta) } label: {
            Image(systemName: symbol + ".circle.fill")
                .font(.system(size: 18))
                .foregroundStyle(.white.opacity(0.5))
        }
        .buttonStyle(.plain)
    }
}

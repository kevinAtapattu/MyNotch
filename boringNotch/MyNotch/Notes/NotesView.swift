//
//  NotesView.swift
//  MyNotch
//

import SwiftUI

struct NotesView: View {
    @ObservedObject var notes = NotesManager.shared
    @FocusState private var focused: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text("Quick note")
                    .font(.system(size: 12, weight: .semibold, design: .rounded))
                    .foregroundStyle(.white)
                Spacer()
                if notes.lastSaved != nil {
                    Label("Saved", systemImage: "checkmark")
                        .font(.system(size: 10))
                        .foregroundStyle(.gray)
                        .transition(.opacity)
                }
                Button {
                    notes.text = ""
                } label: {
                    Image(systemName: "trash").font(.system(size: 11))
                }
                .buttonStyle(.plain)
                .foregroundStyle(notes.text.isEmpty ? Color.gray.opacity(0.4) : Color.white.opacity(0.8))
                .disabled(notes.text.isEmpty)
            }
            .padding(.horizontal, 4)

            ZStack(alignment: .topLeading) {
                TextEditor(text: $notes.text)
                    .focused($focused)
                    .font(.system(size: 12, design: .rounded))
                    .scrollContentBackground(.hidden)
                    .padding(4)
                if notes.text.isEmpty {
                    Text("Jot something down…")
                        .font(.system(size: 12, design: .rounded))
                        .foregroundStyle(.gray)
                        .padding(.horizontal, 9).padding(.vertical, 12)
                        .allowsHitTesting(false)
                }
            }
            .background(RoundedRectangle(cornerRadius: 10).fill(Color.white.opacity(0.08)))
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .onAppear {
            BoringNotchSkyLightWindow.allowsKeyFocus = true
        }
        .onDisappear {
            BoringNotchSkyLightWindow.allowsKeyFocus = false
            notes.saveNow()
        }
    }
}

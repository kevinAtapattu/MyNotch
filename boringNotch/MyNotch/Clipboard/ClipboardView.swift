//
//  ClipboardView.swift
//  MyNotch
//

import SwiftUI

struct ClipboardView: View {
    @ObservedObject var clipboard = ClipboardManager.shared

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text("Clipboard")
                    .font(.system(size: 12, weight: .semibold, design: .rounded))
                    .foregroundStyle(.white)
                Text("\(clipboard.items.count)/\(ClipboardManager.limit)")
                    .font(.system(size: 10, design: .rounded))
                    .foregroundStyle(.gray)
                Spacer()
                Button {
                    clipboard.clear()
                } label: {
                    Label("Clear", systemImage: "trash")
                        .font(.system(size: 11, weight: .medium))
                }
                .buttonStyle(.plain)
                .foregroundStyle(clipboard.items.isEmpty ? Color.gray.opacity(0.5) : Color.white.opacity(0.8))
                .disabled(clipboard.items.isEmpty)
            }
            .padding(.horizontal, 4)

            if clipboard.items.isEmpty {
                VStack(spacing: 4) {
                    Image(systemName: "doc.on.clipboard").font(.title2).foregroundStyle(.gray)
                    Text("Copy something to see it here").font(.caption).foregroundStyle(.gray)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    LazyHStack(spacing: 8) {
                        ForEach(clipboard.items) { item in
                            card(item)
                        }
                    }
                    .padding(.horizontal, 4)
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func card(_ item: ClipboardItem) -> some View {
        let copied = clipboard.lastCopiedID == item.id
        return Button {
            clipboard.copy(item)
        } label: {
            ZStack(alignment: .topLeading) {
                switch item.kind {
                case .text(let text):
                    Text(text.trimmingCharacters(in: .whitespacesAndNewlines))
                        .font(.system(size: 10, design: .monospaced))
                        .foregroundStyle(.white.opacity(0.9))
                        .multilineTextAlignment(.leading)
                        .lineLimit(5)
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                        .padding(7)
                case .image(let image, _):
                    Image(nsImage: image)
                        .resizable()
                        .scaledToFill()
                        .frame(width: 118, height: 82)
                        .clipped()
                }
                if copied {
                    ZStack {
                        Color.black.opacity(0.55)
                        Label("Copied", systemImage: "checkmark.circle.fill")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(.green)
                    }
                    .transition(.opacity)
                }
            }
            .frame(width: 118, height: 82)
            .background(RoundedRectangle(cornerRadius: 10).fill(Color.white.opacity(0.1)))
            .clipShape(RoundedRectangle(cornerRadius: 10))
            .overlay(RoundedRectangle(cornerRadius: 10).stroke(copied ? Color.green.opacity(0.6) : Color.white.opacity(0.08), lineWidth: 1))
            .animation(.smooth, value: copied)
        }
        .buttonStyle(.plain)
        .contextMenu { Button("Remove") { clipboard.remove(item) } }
        .help(item.sourceApp.map { "From \($0)" } ?? "")
    }
}

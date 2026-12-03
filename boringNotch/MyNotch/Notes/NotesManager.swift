//
//  NotesManager.swift
//  MyNotch
//
//  Quick note, saved to Application Support/MyNotch/quicknote.txt.
//

import AppKit
import Foundation

@MainActor
final class NotesManager: ObservableObject {
    static let shared = NotesManager()

    @Published var text: String = "" {
        didSet { if text != oldValue { scheduleSave() } }
    }
    @Published private(set) var lastSaved: Date?

    private var saveTask: Task<Void, Never>?
    private var loading = true

    static var fileURL: URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        return base.appendingPathComponent("MyNotch", isDirectory: true).appendingPathComponent("quicknote.txt")
    }

    private init() {
        if let data = try? Data(contentsOf: Self.fileURL), let saved = String(data: data, encoding: .utf8) {
            text = saved
        }
        loading = false
    }

    private func scheduleSave() {
        guard !loading else { return }
        saveTask?.cancel()
        saveTask = Task { [weak self] in
            try? await Task.sleep(for: .milliseconds(400))
            guard !Task.isCancelled else { return }
            self?.saveNow()
        }
    }

    func saveNow() {
        let url = Self.fileURL
        do {
            try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
            try text.write(to: url, atomically: true, encoding: .utf8)
            lastSaved = Date()
        } catch {
            NSLog("[MyNotch] failed to save note: \(error.localizedDescription)")
        }
    }
}

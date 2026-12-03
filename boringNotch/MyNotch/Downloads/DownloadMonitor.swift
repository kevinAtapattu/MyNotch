//
//  DownloadMonitor.swift
//  MyNotch
//
//  Watches ~/Downloads for browser partial files (.crdownload, .download, .part, ...) and for
//  other files that are growing, and shows progress / a "done" state in the notch.
//

import AppKit
import Defaults
import SwiftUI

@MainActor
final class DownloadMonitor {
    static let shared = DownloadMonitor()

    private struct Tracked {
        var finalName: String
        var lastSize: Int64
        var progress: Double?
        var total: Int64?
        var lastGrowth: Date
    }

    private static let partialExtensions: Set<String> = ["crdownload", "download", "part", "opdownload", "partial", "tmp"]
    private var tracked: [String: Tracked] = [:]   // key: file name on disk
    private var previousSizes: [String: Int64] = [:]
    private var task: Task<Void, Never>?

    /// Real ~/Downloads (the sandbox rewrites NSHomeDirectory, so ask the user database).
    static var downloadsURL: URL {
        let home = getpwuid(getuid()).flatMap { String(cString: $0.pointee.pw_dir) } ?? NSHomeDirectory()
        return URL(fileURLWithPath: home).appendingPathComponent("Downloads", isDirectory: true)
    }

    func start() {
        guard task == nil else { return }
        task = Task { [weak self] in
            while !Task.isCancelled {
                if Defaults[.myDownloadsEnabled] { self?.scan() }
                try? await Task.sleep(for: .seconds(1))
            }
        }
    }

    /// Diagnostic string for the debug hook.
    func diagnostics() -> String {
        do {
            let items = try FileManager.default.contentsOfDirectory(atPath: Self.downloadsURL.path)
            return "path=\(Self.downloadsURL.path) items=\(items.count) tracked=\(tracked.keys.sorted())"
        } catch {
            return "path=\(Self.downloadsURL.path) error=\(error)"
        }
    }

    private func scan() {
        let fm = FileManager.default
        let keys: [URLResourceKey] = [.fileSizeKey, .isDirectoryKey, .creationDateKey, .contentModificationDateKey]
        guard let urls = try? fm.contentsOfDirectory(at: Self.downloadsURL, includingPropertiesForKeys: keys,
                                                     options: [.skipsHiddenFiles]) else { return }
        var seen = Set<String>()
        var sizes: [String: Int64] = [:]
        let now = Date()

        for url in urls {
            let name = url.lastPathComponent
            let values = try? url.resourceValues(forKeys: Set(keys))
            let isDir = values?.isDirectory ?? false
            let ext = url.pathExtension.lowercased()
            var size = Int64(values?.fileSize ?? 0)
            var progress: Double?
            var total: Int64?

            if Self.partialExtensions.contains(ext) {
                if isDir {
                    // Safari .download bundle: Info.plist carries exact byte counts.
                    let plistURL = url.appendingPathComponent("Info.plist")
                    if let dict = NSDictionary(contentsOf: plistURL) as? [String: Any],
                       let loaded = (dict["DownloadEntryProgressBytesSoFar"] as? NSNumber)?.int64Value,
                       let totalBytes = (dict["DownloadEntryProgressTotalToLoad"] as? NSNumber)?.int64Value, totalBytes > 0 {
                        size = loaded; total = totalBytes; progress = Double(loaded) / Double(totalBytes)
                    }
                }
                seen.insert(name)
                sizes[name] = size
                let finalName = url.deletingPathExtension().lastPathComponent
                var entry = tracked[name] ?? Tracked(finalName: finalName, lastSize: size, progress: nil, total: nil, lastGrowth: now)
                if size > entry.lastSize { entry.lastGrowth = now }
                entry.lastSize = size; entry.progress = progress; entry.total = total
                tracked[name] = entry
            } else if !isDir, let created = values?.creationDate, now.timeIntervalSince(created) < 120,
                      let before = previousSizes[name], size > before {
                // A plain file that is growing right after being created (e.g. a direct save).
                seen.insert(name)
                sizes[name] = size
                var entry = tracked[name] ?? Tracked(finalName: name, lastSize: size, progress: nil, total: nil, lastGrowth: now)
                entry.lastGrowth = now; entry.lastSize = size
                tracked[name] = entry
            } else if tracked[name] != nil, let entry = tracked[name], now.timeIntervalSince(entry.lastGrowth) < 2.5 {
                // Growing plain file that paused between scans: keep it alive briefly.
                seen.insert(name); sizes[name] = size
            }
        }
        previousSizes = Dictionary(uniqueKeysWithValues: urls.compactMap { url -> (String, Int64)? in
            guard let s = (try? url.resourceValues(forKeys: [.fileSizeKey]))?.fileSize else { return nil }
            return (url.lastPathComponent, Int64(s))
        })

        // Finished: tracked file is gone (renamed to final name) or stopped growing.
        for (name, entry) in tracked where !seen.contains(name) {
            tracked[name] = nil
            ActivityCenter.shared.remove(id: "download.\(name)")
            if fm.fileExists(atPath: Self.downloadsURL.appendingPathComponent(entry.finalName).path) {
                MyHaptics.tap(.levelChange)
                ActivityCenter.shared.post(
                    NotchActivity(id: "download.done", icon: "checkmark.circle.fill", tint: .green, title: "Done",
                                  subtitle: Self.truncate(entry.finalName), progress: 1, priority: 65),
                    duration: 4)
            }
        }

        // Show the most recently active download.
        if let (name, entry) = tracked.max(by: { $0.value.lastGrowth < $1.value.lastGrowth }) {
            let title = entry.progress.map { "\(Int($0 * 100))%" } ?? Self.sizeString(entry.lastSize)
            ActivityCenter.shared.remove(id: "download.done")
            ActivityCenter.shared.post(
                NotchActivity(id: "download.\(name)", icon: "arrow.down", tint: .cyan, title: title,
                              subtitle: Self.truncate(entry.finalName), progress: entry.progress ?? 0.12, priority: 55))
        }
    }

    private static func truncate(_ s: String) -> String { s.count > 16 ? String(s.prefix(15)) + "…" : s }

    private static func sizeString(_ bytes: Int64) -> String {
        ByteCountFormatter.string(fromByteCount: bytes, countStyle: .file)
    }
}

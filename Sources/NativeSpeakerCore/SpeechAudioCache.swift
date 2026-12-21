import CryptoKit
import Foundation

public struct SpeechAudioCache: Sendable {
    public static let geminiCacheNamespace = "gemini-v2"
    public static let defaultMaxBytes: Int = 50 * 1024 * 1024
    public static let defaultMaxFiles: Int = 200

    private let fileStore: FileStore
    private let maxBytes: Int
    private let maxFiles: Int

    public init(
        fileStore: FileStore = .applicationSupportStore(),
        maxBytes: Int = defaultMaxBytes,
        maxFiles: Int = defaultMaxFiles
    ) {
        self.fileStore = fileStore
        self.maxBytes = max(1, maxBytes)
        self.maxFiles = max(1, maxFiles)
    }

    public static func cacheKey(
        engine: SpeechEngineKind,
        style: SpeechStylePreset,
        accent: SpeechAccent,
        rate: SpeechRatePreset,
        model: String,
        voice: String,
        text: String,
        emotionHint: String?
    ) -> String {
        let engineNamespace = engine == .gemini ? Self.geminiCacheNamespace : engine.rawValue
        let components = [
            engineNamespace,
            style.rawValue,
            accent.rawValue,
            rate.rawValue,
            model,
            voice,
            text,
            emotionHint ?? ""
        ]
        let canonical = components
            .map { "\($0.utf8.count):\($0)" }
            .joined(separator: "|")
        let digest = SHA256.hash(data: Data(canonical.utf8))
        return digest.map { String(format: "%02x", $0) }.joined()
    }

    public func cachedClip(forKey key: String, appliesClientPlaybackRate: Bool = true) -> SynthesizedAudioClip? {
        guard let directory = try? fileStore.speechCacheDirectory() else {
            return nil
        }

        for ext in ["wav", "mp3"] {
            let fileURL = directory.appending(path: "\(key).\(ext)")
            guard FileManager.default.fileExists(atPath: fileURL.path),
                  let data = try? Data(contentsOf: fileURL),
                  !data.isEmpty else {
                continue
            }
            try? FileManager.default.setAttributes([.modificationDate: Date()], ofItemAtPath: fileURL.path)
            return SynthesizedAudioClip(
                data: data,
                fileExtension: ext,
                appliesClientPlaybackRate: appliesClientPlaybackRate
            )
        }
        return nil
    }

    @discardableResult
    public func store(_ clip: SynthesizedAudioClip, forKey key: String) throws -> URL {
        let directory = try fileStore.speechCacheDirectory()
        let ext = clip.fileExtension.lowercased() == "mp3" ? "mp3" : "wav"
        let destination = directory.appending(path: "\(key).\(ext)")
        try clip.data.write(to: destination, options: [.atomic])
        try? FileManager.default.setAttributes([.modificationDate: Date()], ofItemAtPath: destination.path)
        pruneIfNeeded(in: directory, preserving: destination)
        return destination
    }

    public func totalByteSize() -> Int {
        guard let directory = try? fileStore.speechCacheDirectory() else {
            return 0
        }
        return cachedEntries(in: directory).reduce(0) { $0 + $1.size }
    }

    public func clearAll() throws {
        let directory = try fileStore.speechCacheDirectory()
        let urls = (try? FileManager.default.contentsOfDirectory(
            at: directory,
            includingPropertiesForKeys: nil,
            options: [.skipsHiddenFiles]
        )) ?? []
        for url in urls {
            try FileManager.default.removeItem(at: url)
        }
    }

    private struct CacheEntry {
        let url: URL
        let size: Int
        let modifiedAt: Date
    }

    private func cachedEntries(in directory: URL) -> [CacheEntry] {
        let keys: Set<URLResourceKey> = [.isRegularFileKey, .fileSizeKey, .contentModificationDateKey]
        guard let urls = try? FileManager.default.contentsOfDirectory(
            at: directory,
            includingPropertiesForKeys: Array(keys),
            options: [.skipsHiddenFiles]
        ) else {
            return []
        }

        return urls.compactMap { url in
            let ext = url.pathExtension.lowercased()
            guard ext == "wav" || ext == "mp3" else {
                return nil
            }
            guard let values = try? url.resourceValues(forKeys: keys),
                  values.isRegularFile == true else {
                return nil
            }
            return CacheEntry(
                url: url,
                size: values.fileSize ?? 0,
                modifiedAt: values.contentModificationDate ?? .distantPast
            )
        }
    }

    private func pruneIfNeeded(in directory: URL, preserving newestURL: URL) {
        let entries = cachedEntries(in: directory)
            .sorted { $0.modifiedAt < $1.modifiedAt }
        var totalSize = entries.reduce(0) { $0 + $1.size }
        var count = entries.count

        for entry in entries {
            if totalSize <= maxBytes && count <= maxFiles {
                break
            }
            if entry.url.standardizedFileURL == newestURL.standardizedFileURL && count > 1 {
                continue
            }
            if (try? FileManager.default.removeItem(at: entry.url)) != nil {
                totalSize -= entry.size
                count -= 1
            }
        }
        _ = entries.count
    }
}

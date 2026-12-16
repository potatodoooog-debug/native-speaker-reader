import Foundation

public struct CachedModelCatalogEntry: Codable, Equatable, Sendable {
    public var baseURL: String
    public var models: [String]
    public var ttsModels: [String]
    public var fetchedAt: Date

    public init(
        baseURL: String,
        models: [String],
        ttsModels: [String] = [],
        fetchedAt: Date = Date()
    ) {
        self.baseURL = baseURL
        self.models = models
        self.ttsModels = ttsModels
        self.fetchedAt = fetchedAt
    }

    private enum CodingKeys: String, CodingKey {
        case baseURL
        case models
        case ttsModels
        case fetchedAt
    }

    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.baseURL = try container.decode(String.self, forKey: .baseURL)
        self.models = try container.decodeIfPresent([String].self, forKey: .models) ?? []
        self.ttsModels = try container.decodeIfPresent([String].self, forKey: .ttsModels) ?? []
        self.fetchedAt = try container.decodeIfPresent(Date.self, forKey: .fetchedAt) ?? .distantPast
    }
}

public struct AIModelCatalogCache: Sendable {
    public static let defaultTTL: TimeInterval = 24 * 60 * 60
    public let fileURL: URL

    public init(fileURL: URL) {
        self.fileURL = fileURL
    }

    public init(fileStore: FileStore = .applicationSupportStore()) {
        self.fileURL = fileStore.rootDirectory.appending(path: "DiscoveredModelsCache.json")
    }

    public func loadAll() -> [String: CachedModelCatalogEntry] {
        guard let data = try? Data(contentsOf: fileURL),
              let decoded = try? JSONDecoder().decode([String: CachedModelCatalogEntry].self, from: data) else {
            return [:]
        }
        return decoded
    }

    public func entry(forPresetID presetID: String, baseURL: String) -> CachedModelCatalogEntry? {
        let targetBaseURL = Self.normalizeBaseURL(baseURL)
        guard !targetBaseURL.isEmpty,
              let stored = loadAll()[presetID],
              Self.normalizeBaseURL(stored.baseURL) == targetBaseURL else {
            return nil
        }
        return stored
    }

    public func isFresh(entry: CachedModelCatalogEntry, ttl: TimeInterval = defaultTTL, now: Date = Date()) -> Bool {
        guard !entry.models.isEmpty || !entry.ttsModels.isEmpty else {
            return false
        }
        let elapsed = now.timeIntervalSince(entry.fetchedAt)
        return elapsed >= 0 && elapsed <= ttl
    }

    public func save(
        models: [String],
        ttsModels: [String] = [],
        forPresetID presetID: String,
        baseURL: String,
        fetchedAt: Date = Date()
    ) {
        let normalizedURL = Self.normalizeBaseURL(baseURL)
        guard !presetID.isEmpty, !normalizedURL.isEmpty else {
            return
        }

        var all = loadAll()
        all[presetID] = CachedModelCatalogEntry(
            baseURL: normalizedURL,
            models: models,
            ttsModels: ttsModels,
            fetchedAt: fetchedAt
        )
        writeAll(all)
    }

    public func clear(forPresetID presetID: String) {
        var all = loadAll()
        guard all.removeValue(forKey: presetID) != nil else {
            return
        }
        writeAll(all)
    }

    private func writeAll(_ entries: [String: CachedModelCatalogEntry]) {
        guard let data = try? JSONEncoder().encode(entries) else {
            return
        }
        do {
            try FileManager.default.createDirectory(
                at: fileURL.deletingLastPathComponent(),
                withIntermediateDirectories: true
            )
            try data.write(to: fileURL, options: [.atomic])
        } catch {
            // Non-fatal: cache misses simply trigger a fresh sync when Settings opens.
        }
    }

    private static func normalizeBaseURL(_ baseURL: String) -> String {
        baseURL
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .trimmingCharacters(in: CharacterSet(charactersIn: "/"))
            .lowercased()
    }
}

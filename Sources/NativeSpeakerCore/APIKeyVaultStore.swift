import Foundation

public struct APIKeyVaultPayload: Codable, Equatable, Sendable {
    public var version: Int
    public var providerKeysByPresetID: [String: String]
    public var speechKeysByEngineID: [String: String]

    public init(
        version: Int = 1,
        providerKeysByPresetID: [String: String] = [:],
        speechKeysByEngineID: [String: String] = [:]
    ) {
        self.version = version
        self.providerKeysByPresetID = providerKeysByPresetID
        self.speechKeysByEngineID = speechKeysByEngineID
    }

    public var isEmpty: Bool {
        providerKeysByPresetID.isEmpty && speechKeysByEngineID.isEmpty
    }
}

public struct ConfiguredAPIKeysIndex: Codable, Equatable, Sendable {
    public static let fileName = "ConfiguredAPIKeysIndex.json"

    public var configuredProviderPresetIDs: Set<String>
    public var configuredSpeechEngineIDs: Set<String>
    public var legacyMigrationCompleted: Bool

    public init(
        configuredProviderPresetIDs: Set<String> = [],
        configuredSpeechEngineIDs: Set<String> = [],
        legacyMigrationCompleted: Bool = false
    ) {
        self.configuredProviderPresetIDs = configuredProviderPresetIDs
        self.configuredSpeechEngineIDs = configuredSpeechEngineIDs
        self.legacyMigrationCompleted = legacyMigrationCompleted
    }
}

public final class APIKeyVaultStore: @unchecked Sendable {
    private let lock = NSLock()
    private let secretStore: any KeychainStoring
    private let indexFileURL: URL?
    private let cacheInMemory: Bool
    private var unlockedPayload: APIKeyVaultPayload?
    private var cachedIndex: ConfiguredAPIKeysIndex
    private var hasBootstrappedIndex = false
    private var lastAccessDenied = false

    public init(
        secretStore: any KeychainStoring = KeychainStore(),
        indexFileURL: URL? = nil,
        cacheInMemory: Bool = true
    ) {
        self.secretStore = secretStore
        self.indexFileURL = indexFileURL
        self.cacheInMemory = cacheInMemory
        self.cachedIndex = Self.loadIndex(from: indexFileURL) ?? ConfiguredAPIKeysIndex()
    }

    public convenience init(
        secretStore: any KeychainStoring = KeychainStore(),
        fileStore: FileStore,
        cacheInMemory: Bool = true
    ) {
        self.init(
            secretStore: secretStore,
            indexFileURL: fileStore.rootDirectory.appending(path: ConfiguredAPIKeysIndex.fileName),
            cacheInMemory: cacheInMemory
        )
    }

    public var isUnlockedInMemory: Bool {
        lock.withLock {
            cacheInMemory && unlockedPayload != nil
        }
    }

    public var isAccessDenied: Bool {
        lock.withLock {
            lastAccessDenied
        }
    }

    public var currentIndex: ConfiguredAPIKeysIndex {
        lock.withLock {
            cachedIndex
        }
    }

    public func hasConfiguredProviderKeyWithoutPrompting(forPresetID presetID: String) -> Bool {
        let resolvedID = Self.resolvedPresetID(presetID)
        return lock.withLock {
            cachedIndex.configuredProviderPresetIDs.contains(resolvedID)
        }
    }

    public func hasConfiguredSpeechKeyWithoutPrompting(for engine: SpeechEngineKind) -> Bool {
        guard engine.isOnline else {
            return false
        }
        return lock.withLock {
            cachedIndex.configuredSpeechEngineIDs.contains(engine.rawValue)
        }
    }

    @discardableResult
    public func bootstrapIndexWithoutPrompting(activePresetID: String) -> ConfiguredAPIKeysIndex {
        lock.lock()
        defer { lock.unlock() }

        let resolvedActivePresetID = Self.resolvedPresetID(activePresetID)
        var index = Self.loadIndex(from: indexFileURL) ?? cachedIndex
        let hasVault = (try? secretStore.containsItem(account: NativeSpeakerKeychainAccount.consolidatedVaultV1)) ?? false

        var foundLegacyProviderIDs: Set<String> = []
        var foundLegacySpeechIDs: Set<String> = []
        var foundAnyLegacy = false

        if ((try? secretStore.containsItem(account: NativeSpeakerKeychainAccount.openAIAPIKey)) ?? false) {
            foundLegacyProviderIDs.insert(resolvedActivePresetID)
            foundAnyLegacy = true
        }

        for preset in AIProviderPreset.all {
            let account = NativeSpeakerKeychainAccount.apiKeyAccount(forPresetID: preset.id)
            if ((try? secretStore.containsItem(account: account)) ?? false) {
                foundLegacyProviderIDs.insert(preset.id)
                foundAnyLegacy = true
            }
        }

        for engine in SpeechEngineKind.allCases where engine.isOnline {
            let account = NativeSpeakerKeychainAccount.speechAPIKeyAccount(forEngineID: engine.rawValue)
            if ((try? secretStore.containsItem(account: account)) ?? false) {
                foundLegacySpeechIDs.insert(engine.rawValue)
                foundAnyLegacy = true
            }
        }

        if hasVault {
            index.configuredProviderPresetIDs.formUnion(foundLegacyProviderIDs)
            index.configuredSpeechEngineIDs.formUnion(foundLegacySpeechIDs)
            if index.configuredProviderPresetIDs.isEmpty && index.configuredSpeechEngineIDs.isEmpty {
                index.configuredProviderPresetIDs.insert(resolvedActivePresetID)
            }
            index.legacyMigrationCompleted = !foundAnyLegacy
        } else if foundAnyLegacy {
            index.configuredProviderPresetIDs = foundLegacyProviderIDs
            index.configuredSpeechEngineIDs = foundLegacySpeechIDs
            index.legacyMigrationCompleted = false
        } else {
            index.configuredProviderPresetIDs.removeAll()
            index.configuredSpeechEngineIDs.removeAll()
            index.legacyMigrationCompleted = true
        }

        cachedIndex = index
        hasBootstrappedIndex = true
        Self.persistIndex(index, to: indexFileURL)
        return index
    }

    @discardableResult
    public func unlockAndMigrateIfNeeded(activePresetID: String = AIProviderPreset.openAI.id) throws -> APIKeyVaultPayload {
        lock.lock()
        defer { lock.unlock() }
        return try unlockAndMigrateLocked(activePresetID: activePresetID).payload
    }

    public func readProviderKey(forPresetID presetID: String, activePresetID: String = AIProviderPreset.openAI.id) throws -> String? {
        let resolvedID = Self.resolvedPresetID(presetID)
        let payload = try unlockAndMigrateIfNeeded(activePresetID: activePresetID)
        return Self.normalizedSecret(payload.providerKeysByPresetID[resolvedID])
    }

    public func saveProviderKey(_ value: String, forPresetID presetID: String, activePresetID: String = AIProviderPreset.openAI.id) throws {
        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            throw AIClientError.missingAPIKey
        }
        let resolvedID = Self.resolvedPresetID(presetID)

        lock.lock()
        defer { lock.unlock() }
        var payload = try unlockAndMigrateLocked(activePresetID: activePresetID).payload
        payload.providerKeysByPresetID[resolvedID] = trimmed
        try persistPayloadLocked(payload)
    }

    public func deleteProviderKey(forPresetID presetID: String, activePresetID: String = AIProviderPreset.openAI.id) throws {
        let resolvedID = Self.resolvedPresetID(presetID)

        lock.lock()
        defer { lock.unlock() }
        var payload = try unlockAndMigrateLocked(activePresetID: activePresetID).payload
        payload.providerKeysByPresetID.removeValue(forKey: resolvedID)
        try persistPayloadLocked(payload)
    }

    public func readDedicatedSpeechKey(for engine: SpeechEngineKind, activePresetID: String = AIProviderPreset.openAI.id) throws -> String? {
        guard engine.isOnline else {
            return nil
        }
        let payload = try unlockAndMigrateIfNeeded(activePresetID: activePresetID)
        return Self.normalizedSecret(payload.speechKeysByEngineID[engine.rawValue])
    }

    public func saveDedicatedSpeechKey(_ value: String, for engine: SpeechEngineKind, activePresetID: String = AIProviderPreset.openAI.id) throws {
        guard engine.isOnline else {
            throw SpeechSynthesisError.missingAPIKey(engine)
        }
        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            throw SpeechSynthesisError.missingAPIKey(engine)
        }

        lock.lock()
        defer { lock.unlock() }
        var payload = try unlockAndMigrateLocked(activePresetID: activePresetID).payload
        payload.speechKeysByEngineID[engine.rawValue] = trimmed
        try persistPayloadLocked(payload)
    }

    public func deleteDedicatedSpeechKey(for engine: SpeechEngineKind, activePresetID: String = AIProviderPreset.openAI.id) throws {
        guard engine.isOnline else {
            return
        }

        lock.lock()
        defer { lock.unlock() }
        var payload = try unlockAndMigrateLocked(activePresetID: activePresetID).payload
        payload.speechKeysByEngineID.removeValue(forKey: engine.rawValue)
        try persistPayloadLocked(payload)
    }

    @discardableResult
    public func migrateLegacyOpenAIKeyIfNeeded(activePresetID: String) throws -> Bool {
        lock.lock()
        defer { lock.unlock() }
        return try unlockAndMigrateLocked(activePresetID: activePresetID).didPopulateLegacyOpenAIKey
    }

    // MARK: - Locked Internals

    private struct LegacySlot {
        enum Kind {
            case legacyOpenAI(targetPresetID: String)
            case provider(presetID: String)
            case speech(engineID: String)
        }

        let account: String
        let kind: Kind
    }

    private func unlockAndMigrateLocked(
        activePresetID: String
    ) throws -> (payload: APIKeyVaultPayload, didPopulateLegacyOpenAIKey: Bool) {
        if cacheInMemory, let unlockedPayload, cachedIndex.legacyMigrationCompleted {
            lastAccessDenied = false
            return (unlockedPayload, false)
        }

        let resolvedActivePresetID = Self.resolvedPresetID(activePresetID)
        var payload = APIKeyVaultPayload()

        let hasVault = try secretStore.containsItem(account: NativeSpeakerKeychainAccount.consolidatedVaultV1)
        if hasVault {
            do {
                if let raw = try secretStore.read(account: NativeSpeakerKeychainAccount.consolidatedVaultV1) {
                    let trimmedRaw = raw.trimmingCharacters(in: .whitespacesAndNewlines)
                    if !trimmedRaw.isEmpty {
                        guard let data = trimmedRaw.data(using: .utf8),
                              let decoded = try? JSONDecoder().decode(APIKeyVaultPayload.self, from: data) else {
                            throw KeychainError.invalidData
                        }
                        payload = Self.sanitizedPayload(decoded)
                    }
                }
            } catch {
                if KeychainError.isAccessDenied(error) {
                    lastAccessDenied = true
                }
                throw error
            }
        }

        let slots = Self.legacySlots(activePresetID: resolvedActivePresetID)
        var migratedLegacyAccounts: [String] = []
        var didPopulateLegacyOpenAIKey = false

        for slot in slots {
            guard try secretStore.containsItem(account: slot.account) else {
                continue
            }

            let rawSecret: String?
            do {
                rawSecret = try secretStore.read(account: slot.account)
            } catch {
                if KeychainError.isAccessDenied(error) {
                    if !migratedLegacyAccounts.isEmpty {
                        try? saveVaultAndDeleteMigratedLegacyAccountsLocked(
                            payload: payload,
                            migratedLegacyAccounts: migratedLegacyAccounts,
                            markComplete: false
                        )
                    }
                    lastAccessDenied = true
                }
                throw error
            }

            if let secret = Self.normalizedSecret(rawSecret) {
                switch slot.kind {
                case .legacyOpenAI(let targetPresetID):
                    if Self.normalizedSecret(payload.providerKeysByPresetID[targetPresetID]) == nil {
                        payload.providerKeysByPresetID[targetPresetID] = secret
                        didPopulateLegacyOpenAIKey = true
                    }
                case .provider(let presetID):
                    if Self.normalizedSecret(payload.providerKeysByPresetID[presetID]) == nil {
                        payload.providerKeysByPresetID[presetID] = secret
                    }
                case .speech(let engineID):
                    if Self.normalizedSecret(payload.speechKeysByEngineID[engineID]) == nil {
                        payload.speechKeysByEngineID[engineID] = secret
                    }
                }
            }

            migratedLegacyAccounts.append(slot.account)
        }

        if !migratedLegacyAccounts.isEmpty {
            try saveVaultAndDeleteMigratedLegacyAccountsLocked(
                payload: payload,
                migratedLegacyAccounts: migratedLegacyAccounts,
                markComplete: true
            )
        } else {
            let updatedIndex = ConfiguredAPIKeysIndex(
                configuredProviderPresetIDs: Set(payload.providerKeysByPresetID.keys),
                configuredSpeechEngineIDs: Set(payload.speechKeysByEngineID.keys),
                legacyMigrationCompleted: true
            )
            cachedIndex = updatedIndex
            Self.persistIndex(updatedIndex, to: indexFileURL)
            unlockedPayload = cacheInMemory ? payload : nil
            lastAccessDenied = false
        }

        return (payload, didPopulateLegacyOpenAIKey)
    }

    private func saveVaultAndDeleteMigratedLegacyAccountsLocked(
        payload: APIKeyVaultPayload,
        migratedLegacyAccounts: [String],
        markComplete: Bool
    ) throws {
        if !payload.isEmpty {
            let encoded = try Self.encodePayload(payload)
            try secretStore.save(encoded, account: NativeSpeakerKeychainAccount.consolidatedVaultV1)
        }

        for account in migratedLegacyAccounts {
            try? secretStore.delete(account: account)
        }

        if markComplete {
            let updatedIndex = ConfiguredAPIKeysIndex(
                configuredProviderPresetIDs: Set(payload.providerKeysByPresetID.keys),
                configuredSpeechEngineIDs: Set(payload.speechKeysByEngineID.keys),
                legacyMigrationCompleted: true
            )
            cachedIndex = updatedIndex
            Self.persistIndex(updatedIndex, to: indexFileURL)
            unlockedPayload = cacheInMemory ? payload : nil
            lastAccessDenied = false
        } else {
            cachedIndex.configuredProviderPresetIDs.formUnion(payload.providerKeysByPresetID.keys)
            cachedIndex.configuredSpeechEngineIDs.formUnion(payload.speechKeysByEngineID.keys)
            cachedIndex.legacyMigrationCompleted = false
            Self.persistIndex(cachedIndex, to: indexFileURL)
        }
    }

    private func persistPayloadLocked(_ payload: APIKeyVaultPayload) throws {
        let sanitized = Self.sanitizedPayload(payload)
        if sanitized.isEmpty {
            try secretStore.delete(account: NativeSpeakerKeychainAccount.consolidatedVaultV1)
        } else {
            let encoded = try Self.encodePayload(sanitized)
            try secretStore.save(encoded, account: NativeSpeakerKeychainAccount.consolidatedVaultV1)
        }

        let updatedIndex = ConfiguredAPIKeysIndex(
            configuredProviderPresetIDs: Set(sanitized.providerKeysByPresetID.keys),
            configuredSpeechEngineIDs: Set(sanitized.speechKeysByEngineID.keys),
            legacyMigrationCompleted: true
        )
        cachedIndex = updatedIndex
        Self.persistIndex(updatedIndex, to: indexFileURL)
        unlockedPayload = cacheInMemory ? sanitized : nil
        lastAccessDenied = false
    }

    private static func legacySlots(activePresetID: String) -> [LegacySlot] {
        var slots: [LegacySlot] = [
            LegacySlot(
                account: NativeSpeakerKeychainAccount.openAIAPIKey,
                kind: .legacyOpenAI(targetPresetID: activePresetID)
            )
        ]

        for preset in AIProviderPreset.all {
            slots.append(
                LegacySlot(
                    account: NativeSpeakerKeychainAccount.apiKeyAccount(forPresetID: preset.id),
                    kind: .provider(presetID: preset.id)
                )
            )
        }

        for engine in SpeechEngineKind.allCases where engine.isOnline {
            slots.append(
                LegacySlot(
                    account: NativeSpeakerKeychainAccount.speechAPIKeyAccount(forEngineID: engine.rawValue),
                    kind: .speech(engineID: engine.rawValue)
                )
            )
        }

        return slots
    }

    private static func resolvedPresetID(_ presetID: String) -> String {
        let trimmed = presetID.trimmingCharacters(in: .whitespacesAndNewlines)
        return AIProviderPreset.preset(id: trimmed)?.id ?? AIProviderPreset.custom.id
    }

    private static func normalizedSecret(_ raw: String?) -> String? {
        guard let trimmed = raw?.trimmingCharacters(in: .whitespacesAndNewlines), !trimmed.isEmpty else {
            return nil
        }
        return trimmed
    }

    private static func sanitizedPayload(_ payload: APIKeyVaultPayload) -> APIKeyVaultPayload {
        var providers: [String: String] = [:]
        for (key, value) in payload.providerKeysByPresetID {
            if let cleaned = normalizedSecret(value) {
                providers[resolvedPresetID(key)] = cleaned
            }
        }
        var speech: [String: String] = [:]
        for (key, value) in payload.speechKeysByEngineID {
            if let engine = SpeechEngineKind(rawValue: key), engine.isOnline, let cleaned = normalizedSecret(value) {
                speech[engine.rawValue] = cleaned
            }
        }
        return APIKeyVaultPayload(
            version: max(1, payload.version),
            providerKeysByPresetID: providers,
            speechKeysByEngineID: speech
        )
    }

    private static func encodePayload(_ payload: APIKeyVaultPayload) throws -> String {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        let data = try encoder.encode(payload)
        guard let string = String(data: data, encoding: .utf8) else {
            throw KeychainError.invalidData
        }
        return string
    }

    private static func loadIndex(from url: URL?) -> ConfiguredAPIKeysIndex? {
        guard let url, let data = try? Data(contentsOf: url) else {
            return nil
        }
        return try? JSONDecoder().decode(ConfiguredAPIKeysIndex.self, from: data)
    }

    private static func persistIndex(_ index: ConfiguredAPIKeysIndex, to url: URL?) {
        guard let url else {
            return
        }
        let parent = url.deletingLastPathComponent()
        try? FileManager.default.createDirectory(at: parent, withIntermediateDirectories: true)
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        if let data = try? encoder.encode(index) {
            try? data.write(to: url, options: [.atomic])
        }
    }
}

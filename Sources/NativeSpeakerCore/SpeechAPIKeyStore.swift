import Foundation

public struct SpeechAPIKeyStore: Sendable {
    private let vaultStore: APIKeyVaultStore

    public init(vaultStore: APIKeyVaultStore) {
        self.vaultStore = vaultStore
    }

    public init(secretStore: any KeychainStoring = KeychainStore()) {
        self.vaultStore = APIKeyVaultStore(
            secretStore: secretStore,
            indexFileURL: nil,
            cacheInMemory: false
        )
    }

    public func readDedicatedKey(for engine: SpeechEngineKind, activePresetID: String = AIProviderPreset.openAI.id) throws -> String? {
        try vaultStore.readDedicatedSpeechKey(for: engine, activePresetID: activePresetID)
    }

    public func hasDedicatedKey(for engine: SpeechEngineKind, activePresetID: String = AIProviderPreset.openAI.id) throws -> Bool {
        try readDedicatedKey(for: engine, activePresetID: activePresetID) != nil
    }

    public func hasConfiguredDedicatedKeyWithoutPrompting(for engine: SpeechEngineKind, activePresetID: String = AIProviderPreset.openAI.id) -> Bool {
        guard engine.isOnline else {
            return false
        }
        _ = vaultStore.bootstrapIndexWithoutPrompting(activePresetID: activePresetID)
        return vaultStore.hasConfiguredSpeechKeyWithoutPrompting(for: engine)
    }

    public func effectiveKeyStatusWithoutPrompting(
        for engine: SpeechEngineKind,
        activePresetID: String = AIProviderPreset.openAI.id
    ) -> (hasDedicated: Bool, usesSharedProviderKey: Bool) {
        guard engine.isOnline else {
            return (false, false)
        }
        let index = vaultStore.bootstrapIndexWithoutPrompting(activePresetID: activePresetID)
        let hasDedicated = index.configuredSpeechEngineIDs.contains(engine.rawValue)
        if hasDedicated {
            return (true, false)
        }
        switch engine {
        case .openAI:
            return (false, index.configuredProviderPresetIDs.contains(AIProviderPreset.openAI.id))
        case .gemini:
            return (false, index.configuredProviderPresetIDs.contains(AIProviderPreset.gemini.id))
        case .systemOffline, .xaiGrok, .custom:
            return (false, false)
        }
    }

    public func saveDedicatedKey(_ value: String, for engine: SpeechEngineKind, activePresetID: String = AIProviderPreset.openAI.id) throws {
        try vaultStore.saveDedicatedSpeechKey(value, for: engine, activePresetID: activePresetID)
    }

    public func deleteDedicatedKey(for engine: SpeechEngineKind, activePresetID: String = AIProviderPreset.openAI.id) throws {
        try vaultStore.deleteDedicatedSpeechKey(for: engine, activePresetID: activePresetID)
    }

    public func effectiveKey(
        for engine: SpeechEngineKind,
        providerKeyStore: ProviderAPIKeyStore,
        activePresetID: String = AIProviderPreset.openAI.id
    ) throws -> (key: String, usesSharedProviderKey: Bool)? {
        guard engine.isOnline else {
            return nil
        }
        if let dedicated = try readDedicatedKey(for: engine, activePresetID: activePresetID) {
            return (dedicated, false)
        }
        switch engine {
        case .openAI:
            if let sharedOpenAI = try providerKeyStore.readKey(forPresetID: AIProviderPreset.openAI.id, activePresetID: activePresetID) {
                return (sharedOpenAI, true)
            }
        case .gemini:
            if let sharedGemini = try providerKeyStore.readKey(forPresetID: AIProviderPreset.gemini.id, activePresetID: activePresetID) {
                return (sharedGemini, true)
            }
        case .systemOffline, .xaiGrok, .custom:
            break
        }
        return nil
    }
}

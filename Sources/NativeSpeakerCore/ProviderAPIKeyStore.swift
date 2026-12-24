import Foundation

public struct ProviderAPIKeyStore: Sendable {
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

    public func readKey(forPresetID presetID: String, activePresetID: String = AIProviderPreset.openAI.id) throws -> String? {
        try vaultStore.readProviderKey(forPresetID: presetID, activePresetID: activePresetID)
    }

    public func hasSavedKey(forPresetID presetID: String, activePresetID: String = AIProviderPreset.openAI.id) throws -> Bool {
        try readKey(forPresetID: presetID, activePresetID: activePresetID) != nil
    }

    public func hasConfiguredKeyWithoutPrompting(forPresetID presetID: String, activePresetID: String = AIProviderPreset.openAI.id) -> Bool {
        _ = vaultStore.bootstrapIndexWithoutPrompting(activePresetID: activePresetID)
        return vaultStore.hasConfiguredProviderKeyWithoutPrompting(forPresetID: presetID)
    }

    public func saveKey(_ value: String, forPresetID presetID: String, activePresetID: String = AIProviderPreset.openAI.id) throws {
        try vaultStore.saveProviderKey(value, forPresetID: presetID, activePresetID: activePresetID)
    }

    public func deleteKey(forPresetID presetID: String, activePresetID: String = AIProviderPreset.openAI.id) throws {
        try vaultStore.deleteProviderKey(forPresetID: presetID, activePresetID: activePresetID)
    }

    @discardableResult
    public func migrateLegacyKeyIfNeeded(activePresetID: String) throws -> Bool {
        try vaultStore.migrateLegacyOpenAIKeyIfNeeded(activePresetID: activePresetID)
    }
}

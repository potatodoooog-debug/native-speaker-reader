import Foundation

public struct ProviderAPIKeyStore: Sendable {
    private let secretStore: any KeychainStoring

    public init(secretStore: any KeychainStoring = KeychainStore()) {
        self.secretStore = secretStore
    }

    public func readKey(forPresetID presetID: String) throws -> String? {
        let account = NativeSpeakerKeychainAccount.apiKeyAccount(forPresetID: presetID)
        let raw = try secretStore.read(account: account)?
            .trimmingCharacters(in: .whitespacesAndNewlines)
        guard let raw, !raw.isEmpty else {
            return nil
        }
        return raw
    }

    public func hasSavedKey(forPresetID presetID: String) throws -> Bool {
        try readKey(forPresetID: presetID) != nil
    }

    public func saveKey(_ value: String, forPresetID presetID: String) throws {
        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            throw AIClientError.missingAPIKey
        }
        let account = NativeSpeakerKeychainAccount.apiKeyAccount(forPresetID: presetID)
        try secretStore.save(trimmed, account: account)
    }

    public func deleteKey(forPresetID presetID: String) throws {
        let account = NativeSpeakerKeychainAccount.apiKeyAccount(forPresetID: presetID)
        try secretStore.delete(account: account)
    }

    @discardableResult
    public func migrateLegacyKeyIfNeeded(activePresetID: String) throws -> Bool {
        let legacyRaw = try secretStore.read(account: NativeSpeakerKeychainAccount.openAIAPIKey)?
            .trimmingCharacters(in: .whitespacesAndNewlines)
        guard let legacy = legacyRaw, !legacy.isEmpty else {
            return false
        }

        let targetAccount = NativeSpeakerKeychainAccount.apiKeyAccount(forPresetID: activePresetID)
        let existingTarget = try readKey(forPresetID: activePresetID)
        if existingTarget == nil {
            try secretStore.save(legacy, account: targetAccount)
            try secretStore.delete(account: NativeSpeakerKeychainAccount.openAIAPIKey)
            return true
        }

        try secretStore.delete(account: NativeSpeakerKeychainAccount.openAIAPIKey)
        return false
    }
}

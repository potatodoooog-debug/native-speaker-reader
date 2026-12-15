import Foundation

public struct SpeechAPIKeyStore: Sendable {
    private let secretStore: any KeychainStoring

    public init(secretStore: any KeychainStoring = KeychainStore()) {
        self.secretStore = secretStore
    }

    public func readDedicatedKey(for engine: SpeechEngineKind) throws -> String? {
        guard engine.isOnline else {
            return nil
        }
        let account = NativeSpeakerKeychainAccount.speechAPIKeyAccount(forEngineID: engine.rawValue)
        let raw = try secretStore.read(account: account)?
            .trimmingCharacters(in: .whitespacesAndNewlines)
        guard let raw, !raw.isEmpty else {
            return nil
        }
        return raw
    }

    public func hasDedicatedKey(for engine: SpeechEngineKind) throws -> Bool {
        try readDedicatedKey(for: engine) != nil
    }

    public func saveDedicatedKey(_ value: String, for engine: SpeechEngineKind) throws {
        guard engine.isOnline else {
            throw SpeechSynthesisError.missingAPIKey(engine)
        }
        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            throw SpeechSynthesisError.missingAPIKey(engine)
        }
        let account = NativeSpeakerKeychainAccount.speechAPIKeyAccount(forEngineID: engine.rawValue)
        try secretStore.save(trimmed, account: account)
    }

    public func deleteDedicatedKey(for engine: SpeechEngineKind) throws {
        guard engine.isOnline else {
            return
        }
        let account = NativeSpeakerKeychainAccount.speechAPIKeyAccount(forEngineID: engine.rawValue)
        try secretStore.delete(account: account)
    }

    public func effectiveKey(
        for engine: SpeechEngineKind,
        providerKeyStore: ProviderAPIKeyStore
    ) throws -> (key: String, usesSharedProviderKey: Bool)? {
        guard engine.isOnline else {
            return nil
        }
        if let dedicated = try readDedicatedKey(for: engine) {
            return (dedicated, false)
        }
        switch engine {
        case .openAI:
            if let sharedOpenAI = try providerKeyStore.readKey(forPresetID: AIProviderPreset.openAI.id) {
                return (sharedOpenAI, true)
            }
        case .gemini:
            if let sharedGemini = try providerKeyStore.readKey(forPresetID: AIProviderPreset.gemini.id) {
                return (sharedGemini, true)
            }
        case .systemOffline, .xaiGrok, .custom:
            break
        }
        return nil
    }
}

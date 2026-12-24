import Foundation
import NativeSpeakerCore

@main
struct NativeSpeakerAIValidation {
    @MainActor
    static func main() async {
        do {
            try await run()
        } catch {
            print("AI validation failed: \(error.localizedDescription)")
            Foundation.exit(1)
        }
    }

    @MainActor
    private static func run() async throws {
        let store = validationFileStore()
        let repository = LocalReadingRepository(fileStore: store)
        let document = try ensureValidationDocument(in: repository)
        let request = LookupRequest(
            selectedText: "It only needs to make the next sentence easier.",
            surroundingContext: """
            Good small talk does not need to be impressive. It only needs to make the next sentence easier.
            """,
            documentKind: .text
        )

        print("Validation store: \(store.rootDirectory.path)")

        let configurationStore = AIProviderSettingsStore()
        let configuration = readProviderConfiguration(from: configurationStore)
        let selectedPreset = resolvedProviderPreset(
            for: configuration,
            store: configurationStore
        )

        let apiKeyLookup = await readAPIKey(
            forPresetID: selectedPreset.id,
            allowLegacyMigration: !hasProviderEnvironmentOverride
        )
        guard let apiKey = apiKeyLookup.apiKey else {
            print(apiKeyLookup.message)
            print("Set an API key in the app Settings or export AI_PROVIDER_API_KEY to run the live check.")
            let previewResult = try await PreviewAIClient().explain(request, apiKey: "")
            try persistValidationLookup(repository: repository, document: document, request: request, result: previewResult)
            print("Local validation passed with PreviewAIClient and repository history persistence.")
            return
        }

        let client = OpenAIResponsesClient(configuration: configuration)

        print("Provider configuration: \(configurationStore.configurationFileURL.path)")
        print("Resolved provider: \(selectedPreset.title) · \(configuration.endpointKind.title) · \(configuration.model)")
        print("Connection protocol: \(configuration.providerKind.title)")
        print("Endpoint host: \(configuration.redactedEndpointSummary)")
        print("API key detected. Running live validation.")
        let result = try await client.explain(request, apiKey: apiKey)

        try check(!result.chineseExplanation.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty, "Chinese explanation was empty.")
        try check(!result.grammarAnalysis.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty, "Grammar analysis was empty.")
        try persistValidationLookup(repository: repository, document: document, request: request, result: result)

        print("Live validation passed.")
        print("Validation history persisted.")
        print("Returned fields: chineseExplanation, grammarAnalysis, usageScenarios, keyPhrases, naturalExpressionNotes.")
    }

    private static func readAPIKey(
        forPresetID presetID: String,
        allowLegacyMigration: Bool
    ) async -> APIKeyLookupResult {
        if let value = ProcessInfo.processInfo.environment["AI_PROVIDER_API_KEY"]?.trimmingCharacters(in: .whitespacesAndNewlines),
           !value.isEmpty {
            return APIKeyLookupResult(apiKey: value, message: "API key detected from AI_PROVIDER_API_KEY.")
        }

        if let value = ProcessInfo.processInfo.environment["OPENAI_API_KEY"]?.trimmingCharacters(in: .whitespacesAndNewlines),
           !value.isEmpty {
            return APIKeyLookupResult(apiKey: value, message: "API key detected from OPENAI_API_KEY.")
        }

        switch await readKeychainAPIKey(
            forPresetID: presetID,
            allowLegacyMigration: allowLegacyMigration,
            timeoutSeconds: 3
        ) {
        case .success(let key):
            if let key {
                return APIKeyLookupResult(apiKey: key, message: "API key detected from Keychain.")
            }
            return APIKeyLookupResult(
                apiKey: nil,
                message: "No provider API key found in OPENAI_API_KEY, AI_PROVIDER_API_KEY, or Keychain. Live validation skipped."
            )
        case .timedOut:
            return APIKeyLookupResult(
                apiKey: nil,
                message: "Keychain lookup timed out after 3 seconds. Live validation skipped; export AI_PROVIDER_API_KEY to force a live check."
            )
        case .failed(let error):
            return APIKeyLookupResult(
                apiKey: nil,
                message: "Keychain lookup failed: \(error.localizedDescription). Live validation skipped."
            )
        }
    }

    private static func readKeychainAPIKey(
        forPresetID presetID: String,
        allowLegacyMigration: Bool,
        timeoutSeconds: TimeInterval
    ) async -> KeychainLookupResult {
        await withCheckedContinuation { continuation in
            let resumeBox = KeychainLookupContinuation(continuation: continuation)

            DispatchQueue.global(qos: .utility).async {
                do {
                    let vaultStore = APIKeyVaultStore(
                        secretStore: KeychainStore(),
                        indexFileURL: nil,
                        cacheInMemory: true
                    )
                    let store = ProviderAPIKeyStore(vaultStore: vaultStore)
                    if allowLegacyMigration {
                        try store.migrateLegacyKeyIfNeeded(activePresetID: presetID)
                    }
                    let value = try store.readKey(forPresetID: presetID, activePresetID: presetID)
                    resumeBox.resume(.success(value))
                } catch {
                    resumeBox.resume(.failed(error))
                }
            }

            DispatchQueue.global(qos: .utility).asyncAfter(deadline: .now() + timeoutSeconds) {
                resumeBox.resume(.timedOut)
            }
        }
    }

    private static func readProviderConfiguration(from store: AIProviderSettingsStore) -> AIProviderConfiguration {
        let savedConfiguration = store.load()
        let environment = ProcessInfo.processInfo.environment
        let baseURL = environment["AI_PROVIDER_BASE_URL"]?.trimmingCharacters(in: .whitespacesAndNewlines)
        let model = environment["AI_PROVIDER_MODEL"]?.trimmingCharacters(in: .whitespacesAndNewlines)
            ?? environment["OPENAI_MODEL"]?.trimmingCharacters(in: .whitespacesAndNewlines)
        let endpointKind = AIEndpointKind(rawValue: environment["AI_PROVIDER_API_TYPE"]?.trimmingCharacters(in: .whitespacesAndNewlines) ?? "")
        let providerKind = AIProviderKind(rawValue: environment["AI_PROVIDER_KIND"]?.trimmingCharacters(in: .whitespacesAndNewlines) ?? "")

        return AIProviderConfiguration(
            providerKind: providerKind ?? savedConfiguration.providerKind,
            endpointKind: endpointKind ?? savedConfiguration.endpointKind,
            baseURL: baseURL?.isEmpty == false ? baseURL! : savedConfiguration.baseURL,
            model: model?.isEmpty == false ? model! : savedConfiguration.model
        ).normalized
    }

    private static func resolvedProviderPreset(
        for configuration: AIProviderConfiguration,
        store: AIProviderSettingsStore
    ) -> AIProviderPreset {
        if hasProviderEnvironmentOverride {
            return AIProviderPreset.matchingPreset(for: configuration)
        }

        let selectedPresetID = store.loadSelectedPresetID(matching: configuration)
        return AIProviderPreset.preset(id: selectedPresetID)
            ?? AIProviderPreset.matchingPreset(for: configuration)
    }

    private static var hasProviderEnvironmentOverride: Bool {
        let environment = ProcessInfo.processInfo.environment
        return [
            "AI_PROVIDER_BASE_URL",
            "AI_PROVIDER_MODEL",
            "OPENAI_MODEL",
            "AI_PROVIDER_API_TYPE",
            "AI_PROVIDER_KIND"
        ].contains { key in
            environment[key]?.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty == false
        }
    }

    private static func check(_ condition: @autoclosure () -> Bool, _ message: String) throws {
        if !condition() {
            throw ValidationFailure(message)
        }
    }

    @MainActor
    private static func ensureValidationDocument(in repository: LocalReadingRepository) throws -> ReadingDocument {
        if let existing = repository.documents.first(where: { $0.title == "AI Validation Sample" }) {
            return existing
        }

        return try repository.addTextDocument(
            title: "AI Validation Sample",
            text: "Good small talk does not need to be impressive. It only needs to make the next sentence easier."
        )
    }

    @MainActor
    private static func persistValidationLookup(
        repository: LocalReadingRepository,
        document: ReadingDocument,
        request: LookupRequest,
        result: ExplanationResult
    ) throws {
        let historyCount = repository.history.count
        let item = try repository.recordLookup(document: document, request: request, result: result)
        try check(item.documentID == document.id, "Persisted validation lookup lost its document id.")
        try check(repository.history.count == historyCount + 1, "Validation lookup was not persisted.")
    }

    private static func validationFileStore() -> FileStore {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? FileManager.default.temporaryDirectory
        return FileStore(rootDirectory: base.appending(path: "NativeSpeakerReaderValidation", directoryHint: .isDirectory))
    }
}

private struct APIKeyLookupResult {
    var apiKey: String?
    var message: String
}

private enum KeychainLookupResult {
    case success(String?)
    case failed(Error)
    case timedOut
}

private final class KeychainLookupContinuation: @unchecked Sendable {
    private let lock = NSLock()
    private var didResume = false
    private let continuation: CheckedContinuation<KeychainLookupResult, Never>

    init(continuation: CheckedContinuation<KeychainLookupResult, Never>) {
        self.continuation = continuation
    }

    func resume(_ result: KeychainLookupResult) {
        lock.lock()
        defer { lock.unlock() }
        guard !didResume else {
            return
        }
        didResume = true
        continuation.resume(returning: result)
    }
}

private struct ValidationFailure: Error, CustomStringConvertible {
    let description: String

    init(_ description: String) {
        self.description = description
    }
}

private extension String {
    var nilIfEmpty: String? {
        isEmpty ? nil : self
    }
}

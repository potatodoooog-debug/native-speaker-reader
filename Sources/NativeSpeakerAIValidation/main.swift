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

        guard let apiKey = try readAPIKey() else {
            print("No OpenAI API key found in OPENAI_API_KEY or Keychain. Live validation skipped.")
            print("Set an API key in the app Settings or export OPENAI_API_KEY to run the live check.")
            let previewResult = try await PreviewAIClient().explain(request, apiKey: "")
            try persistValidationLookup(repository: repository, document: document, request: request, result: previewResult)
            print("Local validation passed with PreviewAIClient and repository history persistence.")
            return
        }

        let configuration = readProviderConfiguration()
        let client = OpenAIResponsesClient(configuration: configuration)

        print("API key detected. Running live \(configuration.endpointKind.title) validation with \(configuration.providerKind.title).")
        let result = try await client.explain(request, apiKey: apiKey)

        try check(!result.chineseExplanation.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty, "Chinese explanation was empty.")
        try check(!result.grammarAnalysis.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty, "Grammar analysis was empty.")
        try persistValidationLookup(repository: repository, document: document, request: request, result: result)

        print("Live validation passed.")
        print("Validation history persisted.")
        print("Returned fields: chineseExplanation, grammarAnalysis, usageScenarios, keyPhrases, naturalExpressionNotes.")
    }

    private static func readAPIKey() throws -> String? {
        if let value = ProcessInfo.processInfo.environment["OPENAI_API_KEY"]?.trimmingCharacters(in: .whitespacesAndNewlines),
           !value.isEmpty {
            return value
        }

        return try KeychainStore().read(account: NativeSpeakerKeychainAccount.openAIAPIKey)?
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .nilIfEmpty
    }

    private static func readProviderConfiguration() -> AIProviderConfiguration {
        let defaultsConfiguration = AIProviderSettingsStore().load()
        let environment = ProcessInfo.processInfo.environment
        let baseURL = environment["AI_PROVIDER_BASE_URL"]?.trimmingCharacters(in: .whitespacesAndNewlines)
        let model = environment["AI_PROVIDER_MODEL"]?.trimmingCharacters(in: .whitespacesAndNewlines)
            ?? environment["OPENAI_MODEL"]?.trimmingCharacters(in: .whitespacesAndNewlines)
        let endpointKind = AIEndpointKind(rawValue: environment["AI_PROVIDER_API_TYPE"]?.trimmingCharacters(in: .whitespacesAndNewlines) ?? "")
        let providerKind = AIProviderKind(rawValue: environment["AI_PROVIDER_KIND"]?.trimmingCharacters(in: .whitespacesAndNewlines) ?? "")

        return AIProviderConfiguration(
            providerKind: providerKind ?? defaultsConfiguration.providerKind,
            endpointKind: endpointKind ?? defaultsConfiguration.endpointKind,
            baseURL: baseURL?.isEmpty == false ? baseURL! : defaultsConfiguration.baseURL,
            model: model?.isEmpty == false ? model! : defaultsConfiguration.model
        ).normalized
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

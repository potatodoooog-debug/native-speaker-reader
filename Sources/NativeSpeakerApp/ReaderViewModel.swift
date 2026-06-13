import Foundation
import NativeSpeakerCore
import UniformTypeIdentifiers

@MainActor
final class ReaderViewModel: ObservableObject {
    @Published var selectedDocument: ReadingDocument? {
        didSet {
            guard oldValue?.id != selectedDocument?.id else {
                return
            }
            clearSelection()
            refreshAIServiceStatus()
        }
    }
    @Published var selectedText = ""
    @Published var surroundingContext = ""
    @Published var explanation: ExplanationResult?
    @Published var explanationFailure: ExplanationFailure?
    @Published var isExplaining = false
    @Published var statusMessage: String?
    @Published var errorMessage: String?
    @Published var apiKeyDraft = ""
    @Published var providerConfigurationDraft: AIProviderConfiguration
    @Published var isImporting = false
    @Published private(set) var latestSavedLookup: LookupHistoryItem?
    @Published private(set) var aiServiceStatus: AIServiceStatus
    @Published private(set) var aiConnectionCheckStatus: AIConnectionCheckStatus = .idle

    let repository: LocalReadingRepository
    private let previewAIClient = PreviewAIClient()
    private let keychain: KeychainStore
    private let providerSettingsStore: AIProviderSettingsStore
    private let fileStore: FileStore
    private let ocrService: any OCRService
    private let pdfExtractor: PDFTextExtractor
    let isDemoMode: Bool

    init(
        repository: LocalReadingRepository,
        keychain: KeychainStore = KeychainStore(),
        providerSettingsStore: AIProviderSettingsStore = AIProviderSettingsStore(),
        fileStore: FileStore = .applicationSupportStore(),
        ocrService: any OCRService = VisionOCRService(),
        isDemoMode: Bool = false
    ) {
        self.repository = repository
        self.keychain = keychain
        self.providerSettingsStore = providerSettingsStore
        self.fileStore = fileStore
        self.ocrService = ocrService
        self.pdfExtractor = PDFTextExtractor(ocrService: ocrService)
        self.isDemoMode = isDemoMode
        let savedAPIKey = (try? keychain.read(account: NativeSpeakerKeychainAccount.openAIAPIKey)) ?? ""
        let providerConfiguration = providerSettingsStore.load()
        let initialDocument = repository.documents.first
        self.apiKeyDraft = savedAPIKey
        self.providerConfigurationDraft = providerConfiguration
        self.aiServiceStatus = Self.makeAIServiceStatus(
            isDemoMode: isDemoMode,
            isPreviewDocument: DemoHarness.isDemoDocument(initialDocument),
            apiKey: savedAPIKey
        )
        self.selectedDocument = initialDocument
    }

    func refresh() {
        do {
            try repository.refresh()
            if selectedDocument == nil {
                selectedDocument = repository.documents.first
            }
            refreshAIServiceStatus()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func saveAPIKey() {
        do {
            let apiKey = try persistAISettingsDraft()
            statusMessage = apiKey.isEmpty ? "API key removed." : "API key saved in Keychain."
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func addTextDocument(title: String, text: String) {
        do {
            let trimmedTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
            let document = try repository.addTextDocument(
                title: trimmedTitle.isEmpty ? ReadingTextTitle.suggestedTitle(from: text) : trimmedTitle,
                text: text
            )
            selectedDocument = document
            clearSelection()
            refreshAIServiceStatus()
            statusMessage = "Imported \(document.title) · \(document.textMetrics.formattedSummary)."
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func loadDemoArticle() {
        guard let document = DemoHarness.seedDemoContentIfNeeded(in: repository) else {
            errorMessage = "The demo article could not be loaded."
            return
        }
        selectedDocument = document
        clearSelection()
        aiServiceStatus = .preview
        aiConnectionCheckStatus = .idle
        statusMessage = "Loaded \(document.title)."
    }

    func importFile(_ url: URL) {
        Task {
            await importFileAsync(url)
        }
    }

    func fileURL(for document: ReadingDocument) -> URL? {
        guard let fileName = document.fileName else {
            return nil
        }
        return try? fileStore.importedFileURL(named: fileName)
    }

    func updateSelection(text: String, context: String) {
        let didChangeSelection = selectedText != text || surroundingContext != context
        selectedText = text
        surroundingContext = context
        explanationFailure = nil
        if didChangeSelection {
            explanation = nil
            latestSavedLookup = nil
        }
    }

    func explainSelection() {
        Task {
            await explainSelectionAsync()
        }
    }

    func retryExplanation() {
        explainSelection()
    }

    func verifyAIConnection() {
        Task {
            await verifyAIConnectionAsync()
        }
    }

    func toggleFavorite(_ item: LookupHistoryItem) {
        do {
            try repository.toggleFavorite(item)
            objectWillChange.send()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func deleteSelectedDocument() {
        guard let selectedDocument else {
            return
        }
        do {
            try repository.deleteDocument(selectedDocument)
            self.selectedDocument = repository.documents.first
            clearSelection()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func importFileAsync(_ url: URL) async {
        isImporting = true
        defer { isImporting = false }

        let didAccess = url.startAccessingSecurityScopedResource()
        defer {
            if didAccess {
                url.stopAccessingSecurityScopedResource()
            }
        }

        do {
            let kind = kind(for: url)
            let text: String
            switch kind {
            case .text:
                text = try String(contentsOf: url, encoding: .utf8)
            case .image:
                text = try await ocrService.recognizeText(from: url)
            case .pdf:
                text = try await pdfExtractor.extractText(from: url)
            }

            let readableText = text.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !readableText.isEmpty else {
                throw ImportFlowError.noReadableText(kind: kind, fileName: url.lastPathComponent)
            }

            let document = try repository.addImportedDocument(
                title: url.deletingPathExtension().lastPathComponent,
                kind: kind,
                text: readableText,
                originalURL: url
            )
            selectedDocument = document
            clearSelection()
            refreshAIServiceStatus()
            statusMessage = "Imported \(document.title) · \(document.textMetrics.formattedSummary)."
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func explainSelectionAsync() async {
        let trimmed = selectedText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            explanationFailure = ExplanationFailure(
                kind: .emptySelection,
                message: "Please select text in the reader first."
            )
            return
        }

        isExplaining = true
        explanationFailure = nil
        defer { isExplaining = false }

        do {
            let apiKey = try keychain.read(account: NativeSpeakerKeychainAccount.openAIAPIKey) ?? ""
            let request = LookupRequest(
                selectedText: trimmed,
                surroundingContext: surroundingContext,
                documentKind: selectedDocument?.kind ?? .text
            )
            let result = try await explanationClient().explain(request, apiKey: apiKey)
            explanation = result
            let savedLookup = try repository.recordLookup(document: selectedDocument, request: request, result: result)
            latestSavedLookup = savedLookup
            statusMessage = "Explanation saved to History."
        } catch {
            explanationFailure = ExplanationFailure(error: error)
        }
    }

    private func verifyAIConnectionAsync() async {
        aiConnectionCheckStatus = .checking

        do {
            let apiKey = try persistAISettingsDraft()
            guard !apiKey.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
                throw AIClientError.missingAPIKey
            }
            let request = LookupRequest(
                selectedText: "No worries.",
                surroundingContext: "A: Sorry I am late. B: No worries.",
                documentKind: .text
            )
            let result = try await OpenAIResponsesClient(configuration: providerConfigurationDraft).explain(request, apiKey: apiKey)
            guard !result.chineseExplanation.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
                throw AIClientError.invalidResponse
            }
            aiConnectionCheckStatus = .passed(Date())
            statusMessage = "API key saved and connection checked."
        } catch {
            aiConnectionCheckStatus = .failed(ExplanationFailure(error: error))
        }
    }

    private func kind(for url: URL) -> DocumentKind {
        let pathExtension = url.pathExtension.lowercased()
        if pathExtension == "pdf" {
            return .pdf
        }
        if ["png", "jpg", "jpeg", "heic", "tiff", "bmp"].contains(pathExtension) {
            return .image
        }
        return .text
    }

    private func clearSelection() {
        selectedText = ""
        surroundingContext = ""
        explanation = nil
        explanationFailure = nil
        latestSavedLookup = nil
    }

    private func explanationClient() -> any AIClient {
        aiServiceStatus.usesPreviewExplanations
            ? previewAIClient
            : OpenAIResponsesClient(configuration: providerConfigurationDraft)
    }

    @discardableResult
    private func persistAISettingsDraft() throws -> String {
        let trimmed = apiKeyDraft.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty {
            try keychain.delete(account: NativeSpeakerKeychainAccount.openAIAPIKey)
        } else {
            try keychain.save(trimmed, account: NativeSpeakerKeychainAccount.openAIAPIKey)
        }

        providerConfigurationDraft = providerConfigurationDraft.normalized
        _ = try providerConfigurationDraft.endpointURL()
        providerSettingsStore.save(providerConfigurationDraft)
        aiServiceStatus = Self.makeAIServiceStatus(
            isDemoMode: isDemoMode,
            isPreviewDocument: DemoHarness.isDemoDocument(selectedDocument),
            apiKey: trimmed
        )
        return trimmed
    }

    private func refreshAIServiceStatus() {
        let savedAPIKey = (try? keychain.read(account: NativeSpeakerKeychainAccount.openAIAPIKey)) ?? ""
        aiServiceStatus = Self.makeAIServiceStatus(
            isDemoMode: isDemoMode,
            isPreviewDocument: DemoHarness.isDemoDocument(selectedDocument),
            apiKey: savedAPIKey
        )
        aiConnectionCheckStatus = .idle
    }

    private static func makeAIServiceStatus(isDemoMode: Bool, isPreviewDocument: Bool, apiKey: String) -> AIServiceStatus {
        if !apiKey.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return .liveReady
        }
        if isDemoMode {
            return .demo
        }
        if isPreviewDocument {
            return .preview
        }
        return apiKey.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? .missingKey : .liveReady
    }
}

private enum ImportFlowError: LocalizedError {
    case noReadableText(kind: DocumentKind, fileName: String)

    var errorDescription: String? {
        switch self {
        case .noReadableText(let kind, let fileName):
            switch kind {
            case .text:
                "No readable text was found in \(fileName)."
            case .image:
                "No English text was recognized in \(fileName). Try a clearer screenshot or crop."
            case .pdf:
                "No readable text was found in \(fileName). Try a PDF with selectable text or a clearer scan."
            }
        }
    }
}

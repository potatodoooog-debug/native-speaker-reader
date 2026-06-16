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
            readingStateStore.saveLastSelectedDocumentID(selectedDocument?.id)
            if shouldRefreshAIStatusForDocumentChanges {
                refreshAIServiceStatus()
            }
        }
    }
    @Published var selectedText = ""
    @Published var surroundingContext = ""
    @Published var explanation: ExplanationResult?
    @Published var explanationFailure: ExplanationFailure?
    @Published var isExplaining = false
    @Published var importFeedback: ImportFeedback?
    @Published var errorMessage: String?
    @Published var apiKeyDraft = ""
    @Published var providerConfigurationDraft: AIProviderConfiguration
    @Published var selectedProviderPresetID: String
    @Published var isImporting = false
    @Published var pendingTextReveal: TextRevealRequest?
    @Published var pendingPDFPageReveal: PDFPageRevealRequest?
    @Published private(set) var historyDetailItemID: UUID?
    @Published private(set) var historyDetailPrefersFavoritesFilter = false
    @Published private(set) var latestSavedLookup: LookupHistoryItem?
    @Published private(set) var aiServiceStatus: AIServiceStatus
    @Published private(set) var aiConnectionCheckStatus: AIConnectionCheckStatus = .idle
    @Published var hasSavedAPIKey: Bool

    let repository: LocalReadingRepository
    private let previewAIClient = PreviewAIClient()
    let keychain: KeychainStore
    private let providerSettingsStore: AIProviderSettingsStore
    private let readingStateStore: ReadingStateStore
    private let fileStore: FileStore
    private let ocrService: any OCRService
    private let pdfExtractor: PDFTextExtractor
    let isDemoMode: Bool
    private var providerPresetMemory: AIProviderPresetMemory
    private var shouldRefreshAIStatusForDocumentChanges = false
    private var currentSourceAnchor: SourceAnchor?

    init(
        repository: LocalReadingRepository,
        keychain: KeychainStore = KeychainStore(),
        providerSettingsStore: AIProviderSettingsStore = AIProviderSettingsStore(),
        readingStateStore: ReadingStateStore = ReadingStateStore(),
        fileStore: FileStore = .applicationSupportStore(),
        ocrService: any OCRService = VisionOCRService(),
        isDemoMode: Bool = false
    ) {
        self.repository = repository
        self.keychain = keychain
        self.providerSettingsStore = providerSettingsStore
        self.readingStateStore = readingStateStore
        self.fileStore = fileStore
        self.ocrService = ocrService
        self.pdfExtractor = PDFTextExtractor(ocrService: ocrService)
        self.isDemoMode = isDemoMode
        let providerConfiguration = providerSettingsStore.load()
        var presetMemory = providerSettingsStore.loadPresetMemory()
        let initialPresetID = providerSettingsStore.loadSelectedPresetID(matching: providerConfiguration)
        let initialPreset = AIProviderPreset.preset(id: initialPresetID)
            ?? AIProviderPreset.matchingPreset(for: providerConfiguration)
        presetMemory.remember(providerConfiguration, for: initialPreset.id)
        let initialDocument = Self.initialDocument(in: repository, readingStateStore: readingStateStore)
        self.apiKeyDraft = ""
        self.providerConfigurationDraft = providerConfiguration
        self.selectedProviderPresetID = initialPreset.id
        self.providerPresetMemory = presetMemory
        self.hasSavedAPIKey = false
        self.aiServiceStatus = AIServiceStatus.make(
            isDemoMode: isDemoMode,
            isPreviewDocument: DemoHarness.isDemoDocument(initialDocument),
            apiKey: ""
        )
        self.selectedDocument = initialDocument
        readingStateStore.saveLastSelectedDocumentID(initialDocument?.id)
        self.shouldRefreshAIStatusForDocumentChanges = true

        Task {
            await refreshSavedAPIKeyStatus(resetConnectionCheck: false)
        }
    }

    func refresh() {
        do {
            try repository.refresh()
            restoreSelectedDocumentIfNeeded()
            refreshAIServiceStatus()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func saveAPIKey() {
        do {
            let isReplacingKey = APIKeyDraftPolicy.replacementKey(from: apiKeyDraft) != nil
            let apiKey = try persistAISettingsDraft()
            if isReplacingKey {
                showStatus("API key saved in Keychain.", systemImage: "key.fill")
            } else if apiKey.isEmpty {
                showStatus("Provider settings saved. No API key added.", systemImage: "checkmark.circle")
            } else {
                showStatus("Provider settings saved. Existing API key kept.", systemImage: "checkmark.circle")
            }
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func applyProviderPreset(_ preset: AIProviderPreset) {
        rememberCurrentProviderDraft()
        selectedProviderPresetID = preset.id
        providerConfigurationDraft = providerPresetMemory.configuration(for: preset)
        aiConnectionCheckStatus = .idle
    }

    func providerDraftDidChange() {
        rememberCurrentProviderDraft()
        aiConnectionCheckStatus = .idle
    }

    func removeAPIKey() {
        do {
            try keychain.delete(account: NativeSpeakerKeychainAccount.openAIAPIKey)
            apiKeyDraft = ""
            hasSavedAPIKey = false
            providerConfigurationDraft = providerConfigurationDraft.normalized
            rememberCurrentProviderDraft()
            _ = try providerConfigurationDraft.endpointURL()
            providerSettingsStore.save(
                providerConfigurationDraft,
                presetMemory: providerPresetMemory,
                selectedPresetID: selectedProviderPresetID
            )
            aiConnectionCheckStatus = .idle
            refreshAIServiceStatus()
            showStatus("API key removed from Keychain.", systemImage: "key.slash")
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
            importFeedback = .imported(document: document)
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
        refreshAIServiceStatus()
        aiConnectionCheckStatus = .idle
        showStatus("Loaded \(document.title).", systemImage: "play.circle")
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

    func pdfPageIndex(for document: ReadingDocument) -> Int {
        readingStateStore.loadPDFPageIndex(for: document.id) ?? 0
    }

    func updatePDFPageIndex(_ pageIndex: Int, for document: ReadingDocument) {
        readingStateStore.savePDFPageIndex(pageIndex, for: document.id)
    }

    func textScrollFraction(for document: ReadingDocument) -> Double {
        readingStateStore.loadTextScrollFraction(for: document.id) ?? 0
    }

    func updateTextScrollFraction(_ fraction: Double, for document: ReadingDocument) {
        readingStateStore.saveTextScrollFraction(fraction, for: document.id)
    }

    func updateSelection(text: String, context: String, sourceAnchor: SourceAnchor? = nil) {
        let guardResult = SelectionSizeGuard().result(for: text)
        if guardResult.isTooLarge {
            rejectOversizedSelection(guardResult)
            return
        }

        let didChangeSelection = selectedText != text || surroundingContext != context
        selectedText = text
        surroundingContext = context
        currentSourceAnchor = text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? nil : sourceAnchor
        pendingTextReveal = nil
        pendingPDFPageReveal = nil
        explanationFailure = nil
        if didChangeSelection {
            explanation = nil
            historyDetailItemID = nil
            latestSavedLookup = nil
        }
    }

    func rejectOversizedSelection(_ result: SelectionSizeGuardResult) {
        selectedText = ""
        surroundingContext = ""
        currentSourceAnchor = nil
        pendingTextReveal = nil
        pendingPDFPageReveal = nil
        explanation = nil
        latestSavedLookup = nil
        explanationFailure = ExplanationFailure(
            kind: .selectionTooLarge,
            message: oversizedSelectionMessage(for: result)
        )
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

    func openHistoryItem(_ item: LookupHistoryItem, preferFavoritesFilter: Bool = false) {
        if let document = sourceDocument(for: item) {
            selectedDocument = document
            if let range = SourceAnchorValidator.validatedTextRange(
                anchor: item.sourceAnchor,
                selectedText: item.selectedText,
                documentText: document.textContent
            ) {
                pendingTextReveal = TextRevealRequest(documentID: document.id, range: range)
                showStatus("Source passage highlighted in Reader.", systemImage: "text.magnifyingglass")
            } else if let pageIndex = item.sourceAnchor?.pdfPage?.pageIndex,
                      item.sourceAnchor?.kind == .pdfPageSearch {
                pendingPDFPageReveal = PDFPageRevealRequest(documentID: document.id, pageIndex: pageIndex)
                showStatus("Returned to saved page.", systemImage: "book.pages")
            } else if item.sourceAnchor?.kind == .textRange {
                showStatus("Saved source position could not be matched. Showing saved explanation.", systemImage: "text.magnifyingglass")
            }
        } else if item.documentID != nil {
            showStatus("Source document missing. Showing saved explanation.", systemImage: "exclamationmark.triangle")
        }
        historyDetailPrefersFavoritesFilter = preferFavoritesFilter && item.isFavorite
        historyDetailItemID = item.id
    }

    func showCurrentExplanation() {
        historyDetailPrefersFavoritesFilter = false
        historyDetailItemID = nil
    }

    func sourceDocument(for item: LookupHistoryItem) -> ReadingDocument? {
        guard let documentID = item.documentID else {
            return nil
        }
        return repository.documents.first { $0.id == documentID }
    }

    func sourceSummary(for item: LookupHistoryItem) -> String {
        guard item.documentID != nil else {
            return "\(item.documentKind.displayName) · no source document"
        }
        guard let document = sourceDocument(for: item) else {
            return "\(item.documentKind.displayName) · source missing"
        }
        return "\(document.kind.displayName) · \(document.title)"
    }

    func deleteHistoryItem(_ item: LookupHistoryItem) {
        do {
            try repository.deleteHistoryItem(item)
            if latestSavedLookup?.id == item.id {
                latestSavedLookup = nil
            }
            if historyDetailItemID == item.id {
                historyDetailPrefersFavoritesFilter = false
                historyDetailItemID = nil
            }
            showStatus("History item deleted.", systemImage: "trash")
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
            readingStateStore.saveLastSelectedDocumentID(self.selectedDocument?.id)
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

            if let fileSize = try? FileManager.default.attributesOfItem(atPath: url.path)[.size] as? Int,
               let existing = repository.findExistingImport(
                   originalFileName: url.lastPathComponent,
                   fileSize: fileSize,
                   kind: kind
               ) {
                selectedDocument = existing
                clearSelection()
                showStatus("Already imported — switched to existing document.", systemImage: "doc.badge.ellipsis")
                return
            }

            let text: String
            let textCleaningResult: ScreenshotTextCleaningResult?
            let pdfExtractionResult: PDFTextExtractionResult?
            switch kind {
            case .text:
                text = try String(contentsOf: url, encoding: .utf8)
                textCleaningResult = nil
                pdfExtractionResult = nil
            case .image:
                let recognizedText = try await ocrService.recognizeText(from: url)
                let cleaningResult = ScreenshotTextCleaner().clean(recognizedText)
                text = cleaningResult.text
                textCleaningResult = cleaningResult
                pdfExtractionResult = nil
            case .pdf:
                let extractionResult = try await pdfExtractor.extract(from: url)
                text = extractionResult.text
                textCleaningResult = nil
                pdfExtractionResult = extractionResult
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
            importFeedback = .imported(
                document: document,
                cleaningResult: textCleaningResult,
                pdfExtractionResult: pdfExtractionResult
            )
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
                documentKind: selectedDocument?.kind ?? .text,
                sourceAnchor: currentSourceAnchor
            )
            let result = try await explanationClient().explain(request, apiKey: apiKey)
            explanation = result
            let savedLookup = try repository.recordLookup(document: selectedDocument, request: request, result: result)
            historyDetailPrefersFavoritesFilter = false
            historyDetailItemID = nil
            latestSavedLookup = savedLookup
            showStatus("Explanation saved to History.", systemImage: "checkmark.circle.fill")
        } catch {
            explanationFailure = ExplanationFailure(error: error, configuration: providerConfigurationDraft)
        }
    }

    private func verifyAIConnectionAsync() async {
        aiConnectionCheckStatus = .checking

        do {
            let isReplacingKey = APIKeyDraftPolicy.replacementKey(from: apiKeyDraft) != nil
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
            showStatus(
                isReplacingKey ? "API key saved and connection checked." : "Connection checked with saved API key.",
                systemImage: "checkmark.seal"
            )
        } catch {
            aiConnectionCheckStatus = .failed(ExplanationFailure(error: error, configuration: providerConfigurationDraft))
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
        currentSourceAnchor = nil
        pendingTextReveal = nil
        pendingPDFPageReveal = nil
        explanation = nil
        explanationFailure = nil
        historyDetailPrefersFavoritesFilter = false
        historyDetailItemID = nil
        latestSavedLookup = nil
    }

    private func showStatus(_ message: String, systemImage: String) {
        importFeedback = .general(message, systemImage: systemImage)
    }

    private func oversizedSelectionMessage(for result: SelectionSizeGuardResult) -> String {
        if result.wordCount > result.maximumWordCount {
            return "This selection is too large to explain safely (\(result.wordCount) words, \(result.characterCount) characters). Select a shorter paragraph or a few sentences."
        }
        return "This selection is too large to explain safely (\(result.characterCount) characters). Select a shorter paragraph or a few sentences."
    }

    private static func initialDocument(
        in repository: LocalReadingRepository,
        readingStateStore: ReadingStateStore
    ) -> ReadingDocument? {
        guard let lastSelectedDocumentID = readingStateStore.loadLastSelectedDocumentID() else {
            return repository.documents.first
        }
        return repository.documents.first(where: { $0.id == lastSelectedDocumentID }) ?? repository.documents.first
    }

    private func restoreSelectedDocumentIfNeeded() {
        if let selectedDocument,
           repository.documents.contains(where: { $0.id == selectedDocument.id }) {
            return
        }

        selectedDocument = Self.initialDocument(in: repository, readingStateStore: readingStateStore)
    }

    private func explanationClient() -> any AIClient {
        aiServiceStatus.usesPreviewExplanations
            ? previewAIClient
            : OpenAIResponsesClient(configuration: providerConfigurationDraft)
    }

    var aiPathSummary: String {
        let configuration = providerConfigurationDraft.normalized
        let identity = providerDisplayIdentity
        switch aiServiceStatus.mode {
        case .live:
            return "Live · \(identity.providerName) · \(configuration.model)"
        case .demo:
            return "Preview · Demo"
        case .preview:
            return "Preview · Sample"
        case .missingKey:
            return "Not connected · \(identity.providerName)"
        }
    }

    var aiPathDetail: String {
        let configuration = providerConfigurationDraft.normalized
        let identity = providerDisplayIdentity
        switch aiServiceStatus.mode {
        case .live, .missingKey:
            return "\(identity.connectionProtocol) · \(configuration.endpointKind.title) · \(configuration.redactedEndpointSummary)"
        case .demo, .preview:
            return "No network request until a key is saved."
        }
    }

    var providerDisplayIdentity: AIProviderDisplayIdentity {
        let normalized = providerConfigurationDraft.normalized
        let preset = AIProviderPreset.preset(id: selectedProviderPresetID)
            ?? AIProviderPreset.matchingPreset(for: normalized)
        return AIProviderDisplayIdentity(
            providerName: preset.title,
            connectionProtocol: normalized.providerKind.title,
            presetID: preset.id
        )
    }

    @discardableResult
    private func persistAISettingsDraft() throws -> String {
        providerConfigurationDraft = providerConfigurationDraft.normalized
        rememberCurrentProviderDraft()
        _ = try providerConfigurationDraft.endpointURL()
        providerSettingsStore.save(
            providerConfigurationDraft,
            presetMemory: providerPresetMemory,
            selectedPresetID: selectedProviderPresetID
        )

        if let replacementKey = APIKeyDraftPolicy.replacementKey(from: apiKeyDraft) {
            try keychain.save(replacementKey, account: NativeSpeakerKeychainAccount.openAIAPIKey)
            apiKeyDraft = ""
        }

        let savedAPIKey = (try keychain.read(account: NativeSpeakerKeychainAccount.openAIAPIKey)) ?? ""
        hasSavedAPIKey = !savedAPIKey.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        aiServiceStatus = AIServiceStatus.make(
            isDemoMode: isDemoMode,
            isPreviewDocument: DemoHarness.isDemoDocument(selectedDocument),
            apiKey: savedAPIKey
        )
        return savedAPIKey
    }

    private func rememberCurrentProviderDraft() {
        providerConfigurationDraft = providerConfigurationDraft.normalized
        let preset = AIProviderPreset.preset(id: selectedProviderPresetID)
            ?? AIProviderPreset.matchingPreset(for: providerConfigurationDraft)
        providerPresetMemory.remember(providerConfigurationDraft, for: preset.id)
        selectedProviderPresetID = preset.id
    }

    private func refreshAIServiceStatus() {
        Task {
            await refreshSavedAPIKeyStatus(resetConnectionCheck: true)
        }
    }

    private func refreshSavedAPIKeyStatus(resetConnectionCheck: Bool) async {
        let keychain = keychain
        let savedAPIKey = await Task.detached {
            (try? keychain.read(account: NativeSpeakerKeychainAccount.openAIAPIKey)) ?? ""
        }.value

        hasSavedAPIKey = !savedAPIKey.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        aiServiceStatus = AIServiceStatus.make(
            isDemoMode: isDemoMode,
            isPreviewDocument: DemoHarness.isDemoDocument(selectedDocument),
            apiKey: savedAPIKey
        )
        if resetConnectionCheck {
            aiConnectionCheckStatus = .idle
        }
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

struct TextRevealRequest: Equatable, Identifiable {
    let id = UUID()
    var documentID: UUID
    var range: TextSourceRange
}

struct PDFPageRevealRequest: Equatable, Identifiable {
    let id = UUID()
    var documentID: UUID
    var pageIndex: Int
}

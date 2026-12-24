import Combine
import Foundation
import NativeSpeakerCore
import UniformTypeIdentifiers
#if os(macOS)
import AppKit
#endif

enum AppSurface: Equatable {
    case bookshelf
    case reader
}

@MainActor
final class ReaderViewModel: ObservableObject {
    @Published var selectedDocument: ReadingDocument? {
        didSet {
            guard oldValue?.id != selectedDocument?.id else {
                return
            }
            speechService.stop()
            clearSelection()
            readingStateStore.saveLastSelectedDocumentID(selectedDocument?.id)
            if let doc = selectedDocument {
                readingStateStore.saveLastOpenedDate(Date(), for: doc.id)
                currentPDFPageIndex = doc.kind == .pdf
                    ? (readingStateStore.loadPDFPageIndex(for: doc.id) ?? 0)
                    : 0
            } else {
                currentPDFPageIndex = 0
            }
            if shouldRefreshAIStatusForDocumentChanges {
                refreshAIServiceStatus()
            }
        }
    }
    @Published var activeSurface: AppSurface
    @Published var bookshelfDisplayStyle: BookshelfDisplayStyle {
        didSet {
            readingStateStore.saveBookshelfDisplayStyle(bookshelfDisplayStyle)
        }
    }
    @Published var bookshelfSortOrder: BookshelfSortOrder {
        didSet {
            readingStateStore.saveBookshelfSortOrder(bookshelfSortOrder)
        }
    }
    @Published var readerPreferences: ReaderPreferences {
        didSet {
            let normalized = readerPreferences.normalized
            if readerPreferences != normalized {
                readerPreferences = normalized
                return
            }
            readingStateStore.saveReaderPreferences(normalized)
            if oldValue.speechEngine != normalized.speechEngine {
                speechAPIKeyDraft = ""
                speechKeyErrorMessage = nil
                refreshSpeechKeyStatus()
            }
            if oldValue.speechEngine != normalized.speechEngine
                || oldValue.geminiSpeechModelID != normalized.geminiSpeechModelID
                || oldValue.openAISpeechModelID != normalized.openAISpeechModelID
                || oldValue.geminiVoiceID != normalized.geminiVoiceID
                || oldValue.openAIVoiceID != normalized.openAIVoiceID
                || oldValue.xaiVoiceID != normalized.xaiVoiceID
                || oldValue.speechAccent != normalized.speechAccent
                || oldValue.speechStyle != normalized.speechStyle
                || oldValue.speechRate != normalized.speechRate
                || oldValue.speechCustomConfiguration != normalized.speechCustomConfiguration {
                speechService.clearLastPlaybackResult()
            }
        }
    }
    @Published private(set) var currentPDFPageIndex: Int = 0
    @Published private(set) var importProgressText: String?
    @Published private(set) var shouldEnsureSidebarVisibleForReview = false
    @Published var selectedText = ""
    @Published var surroundingContext = ""
    @Published var explanation: ExplanationResult?
    @Published var explanationFailure: ExplanationFailure?
    @Published var isExplaining = false
    @Published var importFeedback: ImportFeedback?
    @Published var errorMessage: String?
    @Published var settingsErrorMessage: String?
    @Published var apiKeyDraft = ""
    @Published var speechAPIKeyDraft = ""
    @Published private(set) var hasSavedDedicatedSpeechAPIKey = false
    @Published private(set) var isUsingSharedProviderSpeechKey = false
    @Published var speechKeyErrorMessage: String?
    @Published private(set) var speechCacheByteCount: Int = 0
    @Published private(set) var askingFollowUpItemID: UUID?
    @Published var followUpErrorMessage: String?
    @Published private(set) var followUpErrorNeedsSettings = false
    @Published private(set) var activeProviderConfiguration: AIProviderConfiguration
    @Published private(set) var activeProviderPresetID: String
    @Published private(set) var hasSavedActiveAPIKey: Bool
    @Published private(set) var isKeychainAccessDenied = false
    @Published private(set) var isAuthorizingKeychain = false
    @Published var providerConfigurationDraft: AIProviderConfiguration
    @Published var selectedProviderPresetID: String
    @Published private(set) var savedPresetIDsWithKeys: Set<String> = []
    @Published private(set) var discoveredModelsByPresetID: [String: [String]] = [:]
    @Published private(set) var discoveredTTSModelsByPresetID: [String: [String]] = [:]
    @Published private(set) var discoveredModelsFetchedAtByPresetID: [String: Date] = [:]
    @Published private(set) var modelPickerOpenToken = UUID()
    @Published private(set) var isFetchingModels = false
    @Published var modelDiscoveryMessage: String?
    @Published var isImporting = false
    @Published var pendingTextReveal: TextRevealRequest?
    @Published var pendingPDFPageReveal: PDFPageRevealRequest?
    @Published private(set) var historyDetailItemID: UUID?
    @Published private(set) var historyDetailOpenToken = UUID()
    @Published private(set) var historyDetailPrefersFavoritesFilter = false
    @Published private(set) var latestSavedLookup: LookupHistoryItem?
    @Published private(set) var aiServiceStatus: AIServiceStatus
    @Published private(set) var aiConnectionCheckStatus: AIConnectionCheckStatus = .idle
    @Published var hasSavedAPIKey: Bool
    @Published private(set) var expandedSidebarDocumentIDs: Set<UUID>
    @Published private(set) var isRemovedSourcesExpanded: Bool
    @Published private(set) var updateInstallationMode: AppUpdateInstallationMode
    @Published private(set) var codeSigningStatus: LocalCodeSigningStatus = .adhoc
    @Published private(set) var isEnablingPersistentSigning = false
    @Published var codeSigningMessage: String?
    @Published private(set) var availableUpdate: AppUpdateCheckResult?
    @Published private(set) var latestUpdateCheckResult: AppUpdateCheckResult?
    @Published private(set) var isCheckingForUpdates = false
    @Published private(set) var isApplyingUpdate = false
    @Published private(set) var updateProgressMessage: String?
    @Published var updateErrorMessage: String?
    @Published var automaticallyChecksForUpdates: Bool {
        didSet {
            updateService.preferencesStore.automaticallyChecksForUpdates = automaticallyChecksForUpdates
        }
    }

    let repository: LocalReadingRepository
    let coverThumbnailService: CoverThumbnailService
    let speechService = SpeechService()
    private let previewAIClient = PreviewAIClient()
    let keychain: any KeychainStoring
    let apiKeyVaultStore: APIKeyVaultStore
    private let apiKeyStore: ProviderAPIKeyStore
    private let speechAPIKeyStore: SpeechAPIKeyStore
    private let speechAudioCache: SpeechAudioCache
    private let speechSynthesisClient: any SpeechSynthesisClient
    private let modelDiscoveryClient: any AIModelDiscoveryClientProtocol
    private let modelCatalogCache: AIModelCatalogCache
    private let aiClientFactory: @Sendable (AIProviderConfiguration) -> any AIClient
    private let providerSettingsStore: AIProviderSettingsStore
    private let readingStateStore: ReadingStateStore
    private let fileStore: FileStore
    private let ocrService: any OCRService
    private let pdfExtractor: PDFTextExtractor
    private let updateService: AppUpdateService
    private let codeSigningService: LocalCodeSigningService
    let isDemoMode: Bool
    private var providerPresetMemory: AIProviderPresetMemory
    private var persistedPresetMemory: AIProviderPresetMemory
    private var activeConnectionTestTask: Task<Void, Never>?
    private var connectionTestGeneration = UUID()
    private var activeModelFetchTask: Task<Void, Never>?
    private var modelFetchGeneration = UUID()
    private var shouldRefreshAIStatusForDocumentChanges = false
    private var currentSourceAnchor: SourceAnchor?
    private var hasRunLaunchUpdateCheck = false
    private var speechServiceCancellable: AnyCancellable?

    init(
        repository: LocalReadingRepository,
        keychain: any KeychainStoring = KeychainStore(),
        providerSettingsStore: AIProviderSettingsStore = AIProviderSettingsStore(),
        readingStateStore: ReadingStateStore = ReadingStateStore(),
        fileStore: FileStore = .applicationSupportStore(),
        ocrService: any OCRService = VisionOCRService(),
        updateService: AppUpdateService = AppUpdateService(),
        codeSigningService: LocalCodeSigningService = LocalCodeSigningService(),
        initialCodeSigningStatus: LocalCodeSigningStatus? = nil,
        speechSynthesisClient: any SpeechSynthesisClient = OnlineSpeechSynthesisClient(),
        modelDiscoveryClient: any AIModelDiscoveryClientProtocol = AIModelDiscoveryClient(),
        aiClientFactory: @escaping @Sendable (AIProviderConfiguration) -> any AIClient = {
            OpenAIResponsesClient(configuration: $0)
        },
        isDemoMode: Bool = false
    ) {
        self.repository = repository
        self.keychain = keychain
        let vaultStore = APIKeyVaultStore(
            secretStore: keychain,
            fileStore: fileStore,
            cacheInMemory: true
        )
        self.apiKeyVaultStore = vaultStore
        self.apiKeyStore = ProviderAPIKeyStore(vaultStore: vaultStore)
        self.speechAPIKeyStore = SpeechAPIKeyStore(vaultStore: vaultStore)
        self.speechAudioCache = SpeechAudioCache(fileStore: fileStore)
        self.speechSynthesisClient = speechSynthesisClient
        self.modelDiscoveryClient = modelDiscoveryClient
        self.modelCatalogCache = AIModelCatalogCache(fileStore: fileStore)
        self.aiClientFactory = aiClientFactory
        self.providerSettingsStore = providerSettingsStore
        self.readingStateStore = readingStateStore
        self.fileStore = fileStore
        self.ocrService = ocrService
        self.pdfExtractor = PDFTextExtractor(ocrService: ocrService)
        self.updateService = updateService
        self.codeSigningService = codeSigningService
        self.isDemoMode = isDemoMode
        self.updateInstallationMode = updateService.detectInstallationMode()
        if let initialCodeSigningStatus {
            self.codeSigningStatus = initialCodeSigningStatus
        }
        self.automaticallyChecksForUpdates = updateService.preferencesStore.automaticallyChecksForUpdates
        let providerConfiguration = providerSettingsStore.load()
        var presetMemory = providerSettingsStore.loadPresetMemory()
        let initialPresetID = providerSettingsStore.loadSelectedPresetID(matching: providerConfiguration)
        let initialPreset = AIProviderPreset.preset(id: initialPresetID)
            ?? AIProviderPreset.matchingPreset(for: providerConfiguration)
        presetMemory.remember(providerConfiguration, for: initialPreset.id)
        let initialDocument = Self.initialDocument(in: repository, readingStateStore: readingStateStore)
        self.apiKeyDraft = ""
        self.activeProviderConfiguration = providerConfiguration
        self.activeProviderPresetID = initialPreset.id
        self.hasSavedActiveAPIKey = false
        self.providerConfigurationDraft = providerConfiguration
        self.selectedProviderPresetID = initialPreset.id
        self.providerPresetMemory = presetMemory
        self.persistedPresetMemory = presetMemory
        self.hasSavedAPIKey = false
        self.expandedSidebarDocumentIDs = readingStateStore.loadExpandedSidebarDocumentIDs()
        self.isRemovedSourcesExpanded = readingStateStore.loadRemovedSourcesExpanded()
        self.coverThumbnailService = CoverThumbnailService(fileStore: fileStore)
        self.bookshelfDisplayStyle = readingStateStore.loadBookshelfDisplayStyle()
        self.bookshelfSortOrder = readingStateStore.loadBookshelfSortOrder()
        self.readerPreferences = readingStateStore.loadReaderPreferences()
        self.currentPDFPageIndex = initialDocument.flatMap { doc in
            doc.kind == .pdf ? readingStateStore.loadPDFPageIndex(for: doc.id) : nil
        } ?? 0
        self.activeSurface = initialDocument == nil ? .bookshelf : .reader
        self.aiServiceStatus = AIServiceStatus.make(
            isDemoMode: isDemoMode,
            isPreviewDocument: DemoHarness.isDemoDocument(initialDocument),
            apiKey: ""
        )
        self.selectedDocument = initialDocument
        readingStateStore.saveLastSelectedDocumentID(initialDocument?.id)
        if let initialDocument {
            readingStateStore.saveLastOpenedDate(Date(), for: initialDocument.id)
        }
        self.shouldRefreshAIStatusForDocumentChanges = true
        self.speechServiceCancellable = speechService.objectWillChange.sink { [weak self] _ in
            self?.objectWillChange.send()
        }

        self.refreshConfiguredKeyIndicatorsWithoutPrompting(resetConnectionCheck: false)
        self.refreshSpeechKeyStatus()

        Task {
            if initialCodeSigningStatus == nil {
                await refreshCodeSigningStatus()
            }
            refreshSpeechCacheSize()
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

    func beginSettingsSession() {
        cancelInFlightSettingsTasks()
        providerConfigurationDraft = activeProviderConfiguration
        selectedProviderPresetID = activeProviderPresetID
        var loadedMemory = providerSettingsStore.loadPresetMemory()
        loadedMemory.remember(activeProviderConfiguration, for: activeProviderPresetID)
        providerPresetMemory = loadedMemory
        persistedPresetMemory = loadedMemory
        apiKeyDraft = ""
        settingsErrorMessage = nil
        modelDiscoveryMessage = nil
        speechAPIKeyDraft = ""
        speechKeyErrorMessage = nil
        hasSavedAPIKey = hasSavedActiveAPIKey
        refreshConfiguredKeyIndicatorsWithoutPrompting(resetConnectionCheck: false)
        refreshSpeechKeyStatus()
        refreshSpeechCacheSize()
        hydrateCachedModels(forPresetID: selectedProviderPresetID, baseURL: providerConfigurationDraft.baseURL)
        hydrateSpeechCatalogsFromCache()
        autoSyncModelsIfNeeded(for: selectedProviderPresetID)
        Task {
            await refreshCodeSigningStatus()
        }
    }

    var hasUnsavedSettingsChanges: Bool {
        if !apiKeyDraft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return true
        }
        guard let preset = AIProviderPreset.preset(id: selectedProviderPresetID) else {
            return false
        }
        let draft = providerConfigurationDraft.normalized
        if selectedProviderPresetID == activeProviderPresetID {
            return draft != activeProviderConfiguration.normalized
        }
        return draft != persistedPresetMemory.configuration(for: preset).normalized
    }

    @discardableResult
    func saveAPIKey() -> Bool {
        saveSelectedProviderOnly()
    }

    @discardableResult
    func saveSelectedProviderOnly() -> Bool {
        settingsErrorMessage = nil
        speechKeyErrorMessage = nil
        let targetPresetID = selectedProviderPresetID
        let committed = providerConfigurationDraft.normalized
        do {
            _ = try committed.endpointURL()
            if !speechAPIKeyDraft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
               readerPreferences.speechEngine.isOnline {
                guard saveSpeechAPIKeyDraft() else {
                    return false
                }
            }
            let isReplacingKey = APIKeyDraftPolicy.replacementKey(from: apiKeyDraft) != nil
            let savedKey = try persistInspectorDraft(activate: targetPresetID == activeProviderPresetID)
            refreshSpeechKeyStatus()
            let providerTitle = draftProviderDisplayIdentity.providerName
            if isReplacingKey {
                showStatus("Saved \(providerTitle) API key in Keychain.", systemImage: "key.fill")
            } else if savedKey.isEmpty {
                showStatus("Saved \(providerTitle) settings.", systemImage: "checkmark.circle")
            } else {
                showStatus("Saved \(providerTitle) settings.", systemImage: "checkmark.circle")
            }
            return true
        } catch let aiError as AIClientError {
            aiConnectionCheckStatus = .failed(
                ExplanationFailure(error: aiError, configuration: committed, presetID: targetPresetID)
            )
            return false
        } catch {
            if KeychainError.isAccessDenied(error) {
                isKeychainAccessDenied = true
                settingsErrorMessage = nil
            } else {
                settingsErrorMessage = error.localizedDescription
            }
            return false
        }
    }

    func applyProviderPreset(_ preset: AIProviderPreset) {
        selectSettingsProviderPreset(preset)
    }

    func selectSettingsProviderPreset(_ preset: AIProviderPreset) {
        cancelInFlightSettingsTasks()
        rememberCurrentProviderDraft()
        selectedProviderPresetID = preset.id
        providerConfigurationDraft = providerPresetMemory.configuration(for: preset)
        apiKeyDraft = ""
        settingsErrorMessage = nil
        modelDiscoveryMessage = nil
        aiConnectionCheckStatus = .idle
        hasSavedAPIKey = savedPresetIDsWithKeys.contains(preset.id)
        hydrateCachedModels(forPresetID: preset.id, baseURL: providerConfigurationDraft.baseURL)
        autoSyncModelsIfNeeded(for: preset.id)
    }

    func selectProviderRegion(_ region: AIProviderRegionEndpoint) {
        cancelInFlightSettingsTasks()
        providerConfigurationDraft.baseURL = region.baseURL
        settingsErrorMessage = nil
        modelDiscoveryMessage = nil
        aiConnectionCheckStatus = .idle
        rememberCurrentProviderDraft()
        hydrateCachedModels(forPresetID: selectedProviderPresetID, baseURL: providerConfigurationDraft.baseURL)
        autoSyncModelsIfNeeded(for: selectedProviderPresetID)
    }

    func resetSelectedPresetToDefault() {
        guard let preset = AIProviderPreset.preset(id: selectedProviderPresetID),
              !preset.requiresManualConnectionDetails else {
            return
        }
        cancelInFlightSettingsTasks()
        providerPresetMemory.reset(for: preset.id)
        providerConfigurationDraft = preset.configuration.normalized
        settingsErrorMessage = nil
        modelDiscoveryMessage = nil
        aiConnectionCheckStatus = .idle
        hydrateCachedModels(forPresetID: preset.id, baseURL: providerConfigurationDraft.baseURL)
    }

    func providerDraftDidChange() {
        // Do NOT mutate providerConfigurationDraft mid-typing (preserves spaces and empty fields).
        settingsErrorMessage = nil
        modelDiscoveryMessage = nil
        if !isCheckingAIConnection {
            aiConnectionCheckStatus = .idle
        }
    }

    func cancelSettingsEdits() {
        cancelInFlightSettingsTasks()
        let draftDiverged = providerConfigurationDraft.normalized != activeProviderConfiguration.normalized
            || selectedProviderPresetID != activeProviderPresetID
        providerConfigurationDraft = activeProviderConfiguration
        selectedProviderPresetID = activeProviderPresetID
        var loadedMemory = providerSettingsStore.loadPresetMemory()
        loadedMemory.remember(activeProviderConfiguration, for: activeProviderPresetID)
        providerPresetMemory = loadedMemory
        persistedPresetMemory = loadedMemory
        apiKeyDraft = ""
        settingsErrorMessage = nil
        modelDiscoveryMessage = nil
        speechAPIKeyDraft = ""
        speechKeyErrorMessage = nil
        hasSavedAPIKey = hasSavedActiveAPIKey
        if draftDiverged, case .failed = aiConnectionCheckStatus {
            aiConnectionCheckStatus = .idle
        }
        hydrateSpeechCatalogsFromCache()
    }

    func activateSavedProvider(_ presetID: String) {
        settingsErrorMessage = nil
        let preset = AIProviderPreset.preset(id: presetID) ?? .custom
        do {
            if selectedProviderPresetID != preset.id {
                selectSettingsProviderPreset(preset)
            } else {
                cancelInFlightSettingsTasks()
            }
            let savedKey = try persistInspectorDraft(activate: true)
            aiConnectionCheckStatus = .idle
            refreshSpeechKeyStatus()
            let modelName = activeProviderConfiguration.model
            if savedKey.isEmpty {
                showStatus("Selected \(preset.title) · add an API key to run live Explain.", systemImage: "key.slash")
            } else {
                showStatus("Switched active provider to \(preset.title) · \(modelName).", systemImage: "checkmark.circle.fill")
            }
        } catch let aiError as AIClientError {
            aiConnectionCheckStatus = .failed(
                ExplanationFailure(error: aiError, configuration: providerConfigurationDraft, presetID: preset.id)
            )
        } catch {
            if KeychainError.isAccessDenied(error) {
                isKeychainAccessDenied = true
                settingsErrorMessage = nil
            } else {
                settingsErrorMessage = error.localizedDescription
            }
        }
    }

    func fetchAvailableModels(autoOpenPicker: Bool = true, silentOnError: Bool = false) {
        activeModelFetchTask?.cancel()
        let generation = UUID()
        modelFetchGeneration = generation
        let targetPresetID = selectedProviderPresetID
        let draftConfig = providerConfigurationDraft.normalized
        let draftKey = APIKeyDraftPolicy.replacementKey(from: apiKeyDraft)

        if !silentOnError {
            isFetchingModels = true
            modelDiscoveryMessage = nil
        }

        activeModelFetchTask = Task {
            defer {
                if self.modelFetchGeneration == generation {
                    self.isFetchingModels = false
                }
            }
            do {
                let resolvedKey: String
                if let draftKey {
                    resolvedKey = draftKey
                } else {
                    let store = self.apiKeyStore
                    let activePresetID = self.activeProviderPresetID
                    resolvedKey = try await Task.detached {
                        (try store.readKey(forPresetID: targetPresetID, activePresetID: activePresetID)) ?? ""
                    }.value
                    self.isKeychainAccessDenied = false
                }
                guard !Task.isCancelled, self.modelFetchGeneration == generation else {
                    return
                }
                guard !resolvedKey.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
                    if !silentOnError, self.selectedProviderPresetID == targetPresetID {
                        self.modelDiscoveryMessage = "请先粘贴或保存该平台的 API Key 再拉取模型。"
                    }
                    return
                }
                if silentOnError {
                    self.isFetchingModels = true
                }
                let catalog = try await modelDiscoveryClient.fetchModelCatalog(
                    configuration: draftConfig,
                    apiKey: resolvedKey
                )
                let fetchedAt = Date()
                if !catalog.chatModels.isEmpty || !catalog.ttsModels.isEmpty {
                    modelCatalogCache.save(
                        models: catalog.chatModels,
                        ttsModels: catalog.ttsModels,
                        forPresetID: targetPresetID,
                        baseURL: draftConfig.baseURL,
                        fetchedAt: fetchedAt
                    )
                }
                guard !Task.isCancelled,
                      self.modelFetchGeneration == generation,
                      self.selectedProviderPresetID == targetPresetID else {
                    if !catalog.ttsModels.isEmpty,
                       (targetPresetID == AIProviderPreset.gemini.id || targetPresetID == AIProviderPreset.openAI.id) {
                        self.discoveredTTSModelsByPresetID[targetPresetID] = catalog.ttsModels
                    }
                    return
                }
                if !catalog.chatModels.isEmpty || !catalog.ttsModels.isEmpty {
                    discoveredModelsByPresetID[targetPresetID] = catalog.chatModels
                    discoveredTTSModelsByPresetID[targetPresetID] = catalog.ttsModels
                    discoveredModelsFetchedAtByPresetID[targetPresetID] = fetchedAt
                }
                if !silentOnError {
                    if catalog.chatModels.isEmpty {
                        modelDiscoveryMessage = "接口已响应，但未返回可用对话模型，请直接输入模型名。"
                    } else {
                        modelDiscoveryMessage = "已同步 \(catalog.chatModels.count) 个模型"
                        if autoOpenPicker {
                            modelPickerOpenToken = UUID()
                        }
                    }
                }
            } catch is CancellationError {
                return
            } catch let urlError as URLError where urlError.code == .cancelled {
                return
            } catch let error as AIClientError {
                guard !silentOnError,
                      !Task.isCancelled,
                      self.modelFetchGeneration == generation,
                      self.selectedProviderPresetID == targetPresetID else {
                    return
                }
                if case .requestFailed(404, _) = error {
                    modelDiscoveryMessage = "当前接口未提供 /models 列表，请直接输入或点选下方推荐模型。"
                } else {
                    modelDiscoveryMessage = AIProviderDiagnostics.diagnose(
                        error,
                        configuration: draftConfig,
                        presetID: targetPresetID
                    ).summary
                }
            } catch {
                if KeychainError.isAccessDenied(error) {
                    self.isKeychainAccessDenied = true
                }
                guard !silentOnError,
                      !Task.isCancelled,
                      self.modelFetchGeneration == generation,
                      self.selectedProviderPresetID == targetPresetID else {
                    return
                }
                modelDiscoveryMessage = AIProviderDiagnostics.diagnose(
                    error,
                    configuration: draftConfig,
                    presetID: targetPresetID
                ).summary
            }
        }
    }

    func applySuggestedModelAndRetest(_ model: String) {
        let trimmed = model.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            return
        }
        providerConfigurationDraft.model = trimmed
        providerDraftDidChange()
        testAndActivateSelectedProvider()
    }

    func availableSpeechModels(for engine: SpeechEngineKind) -> [SpeechModelOption] {
        let curated = SpeechModelOption.catalog(for: engine)
        let discovered: [String] = switch engine {
        case .gemini:
            discoveredTTSModelsByPresetID[AIProviderPreset.gemini.id] ?? []
        case .openAI:
            discoveredTTSModelsByPresetID[AIProviderPreset.openAI.id] ?? []
        case .systemOffline, .xaiGrok, .custom:
            []
        }

        var options = curated
        var seen = Set(curated.map(\.id))
        for modelID in discovered {
            let trimmed = modelID.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmed.isEmpty, seen.insert(trimmed).inserted else {
                continue
            }
            options.append(SpeechModelOption(id: trimmed, title: "\(trimmed) · 已同步", isDiscovered: true))
        }
        if let selectedID = readerPreferences.selectedSpeechModelID(for: engine),
           seen.insert(selectedID).inserted {
            options.append(SpeechModelOption(id: selectedID, title: selectedID, isDiscovered: false))
        }
        return options
    }

    private func hydrateCachedModels(forPresetID presetID: String, baseURL: String) {
        if let entry = modelCatalogCache.entry(forPresetID: presetID, baseURL: baseURL) {
            discoveredModelsByPresetID[presetID] = entry.models
            discoveredTTSModelsByPresetID[presetID] = entry.ttsModels
            discoveredModelsFetchedAtByPresetID[presetID] = entry.fetchedAt
        } else {
            discoveredModelsByPresetID.removeValue(forKey: presetID)
            discoveredTTSModelsByPresetID.removeValue(forKey: presetID)
            discoveredModelsFetchedAtByPresetID.removeValue(forKey: presetID)
        }
    }

    private func hydrateSpeechCatalogsFromCache() {
        for preset in [AIProviderPreset.gemini, AIProviderPreset.openAI] {
            let config = (preset.id == activeProviderPresetID)
                ? activeProviderConfiguration
                : providerPresetMemory.configuration(for: preset)
            if let entry = modelCatalogCache.entry(forPresetID: preset.id, baseURL: config.baseURL) {
                discoveredTTSModelsByPresetID[preset.id] = entry.ttsModels
            }
        }
    }

    private func autoSyncModelsIfNeeded(for presetID: String) {
        guard apiKeyVaultStore.isUnlockedInMemory else {
            return
        }
        let hasKnownSavedKey = savedPresetIDsWithKeys.contains(presetID)
            || (selectedProviderPresetID == presetID && hasSavedAPIKey)
        guard hasKnownSavedKey else {
            return
        }
        let draft = providerConfigurationDraft.normalized
        guard !draft.baseURL.isEmpty,
              (try? AIModelDiscoveryClient.modelsEndpointURL(for: draft)) != nil else {
            return
        }
        if let cached = modelCatalogCache.entry(forPresetID: presetID, baseURL: draft.baseURL),
           modelCatalogCache.isFresh(entry: cached) {
            return
        }
        fetchAvailableModels(autoOpenPicker: false, silentOnError: true)
    }

    func testAndActivateSelectedProvider() {
        activeConnectionTestTask?.cancel()
        let generation = UUID()
        connectionTestGeneration = generation
        activeConnectionTestTask = Task {
            await testAndActivateSelectedProviderAsync(generation: generation)
        }
    }

    private var isCheckingAIConnection: Bool {
        if case .checking = aiConnectionCheckStatus {
            return true
        }
        return false
    }

    private func cancelInFlightSettingsTasks() {
        activeConnectionTestTask?.cancel()
        activeConnectionTestTask = nil
        connectionTestGeneration = UUID()
        activeModelFetchTask?.cancel()
        activeModelFetchTask = nil
        modelFetchGeneration = UUID()
        isFetchingModels = false
        if isCheckingAIConnection {
            aiConnectionCheckStatus = .idle
        }
    }

    func removeAPIKey() {
        settingsErrorMessage = nil
        let targetPresetID = selectedProviderPresetID
        let providerName = draftProviderDisplayIdentity.providerName
        do {
            try apiKeyStore.deleteKey(forPresetID: targetPresetID, activePresetID: activeProviderPresetID)
            isKeychainAccessDenied = false
            apiKeyDraft = ""
            hasSavedAPIKey = false
            savedPresetIDsWithKeys.remove(targetPresetID)
            if targetPresetID == activeProviderPresetID {
                hasSavedActiveAPIKey = false
                aiConnectionCheckStatus = .idle
                aiServiceStatus = AIServiceStatus.make(
                    isDemoMode: isDemoMode,
                    isPreviewDocument: DemoHarness.isDemoDocument(selectedDocument),
                    apiKey: ""
                )
            }
            showStatus("API key removed for \(providerName).", systemImage: "key.slash")
            refreshSpeechKeyStatus()
        } catch {
            if KeychainError.isAccessDenied(error) {
                isKeychainAccessDenied = true
                settingsErrorMessage = nil
            } else {
                settingsErrorMessage = error.localizedDescription
            }
        }
    }

    func refreshSpeechKeyStatus() {
        let engine = readerPreferences.speechEngine
        guard engine.isOnline else {
            hasSavedDedicatedSpeechAPIKey = false
            isUsingSharedProviderSpeechKey = false
            return
        }
        let status = speechAPIKeyStore.effectiveKeyStatusWithoutPrompting(
            for: engine,
            activePresetID: activeProviderPresetID
        )
        hasSavedDedicatedSpeechAPIKey = status.hasDedicated
        isUsingSharedProviderSpeechKey = status.usesSharedProviderKey
    }

    @discardableResult
    func saveSpeechAPIKeyDraft() -> Bool {
        speechKeyErrorMessage = nil
        let engine = readerPreferences.speechEngine
        guard engine.isOnline else {
            return true
        }
        let trimmed = speechAPIKeyDraft.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            return false
        }
        do {
            try speechAPIKeyStore.saveDedicatedKey(trimmed, for: engine, activePresetID: activeProviderPresetID)
            isKeychainAccessDenied = false
            speechAPIKeyDraft = ""
            hasSavedDedicatedSpeechAPIKey = true
            isUsingSharedProviderSpeechKey = false
            showStatus("\(engine.title) speech key saved in Keychain.", systemImage: "key.fill")
            return true
        } catch {
            if KeychainError.isAccessDenied(error) {
                isKeychainAccessDenied = true
                speechKeyErrorMessage = nil
            } else {
                speechKeyErrorMessage = error.localizedDescription
            }
            return false
        }
    }

    func removeDedicatedSpeechAPIKey() {
        speechKeyErrorMessage = nil
        let engine = readerPreferences.speechEngine
        do {
            try speechAPIKeyStore.deleteDedicatedKey(for: engine, activePresetID: activeProviderPresetID)
            isKeychainAccessDenied = false
            speechAPIKeyDraft = ""
            refreshSpeechKeyStatus()
            showStatus("Removed dedicated \(engine.title) speech key.", systemImage: "key.slash")
        } catch {
            if KeychainError.isAccessDenied(error) {
                isKeychainAccessDenied = true
                speechKeyErrorMessage = nil
            } else {
                speechKeyErrorMessage = error.localizedDescription
            }
        }
    }

    func clearSpeechCache() {
        speechKeyErrorMessage = nil
        do {
            try speechAudioCache.clearAll()
            speechCacheByteCount = 0
            showStatus("Cleared cached speech audio.", systemImage: "trash")
        } catch {
            speechKeyErrorMessage = error.localizedDescription
        }
    }

    func refreshSpeechCacheSize() {
        let cache = speechAudioCache
        Task {
            let bytes = await Task.detached {
                cache.totalByteSize()
            }.value
            speechCacheByteCount = bytes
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
            activeSurface = .reader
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
        activeSurface = .reader
        showStatus("Loaded \(document.title).", systemImage: "play.circle")
    }

    func importFile(_ url: URL) {
        importFiles([url], openInReaderWhenFinished: true)
    }

    func importFiles(_ urls: [URL], openInReaderWhenFinished: Bool) {
        guard !urls.isEmpty else {
            return
        }
        Task {
            await importFilesAsync(urls, openInReaderWhenFinished: openInReaderWhenFinished)
        }
    }

    func openBookshelf() {
        speechService.stop()
        activeSurface = .bookshelf
    }

    func openReader() {
        guard selectedDocument != nil else {
            return
        }
        activeSurface = .reader
    }

    func toggleBookshelf() {
        if activeSurface == .bookshelf {
            openReader()
        } else {
            openBookshelf()
        }
    }

    func openDocumentFromBookshelf(_ document: ReadingDocument) {
        selectedDocument = document
        readingStateStore.saveLastOpenedDate(Date(), for: document.id)
        activeSurface = .reader
    }

    func openDocumentForFavoritesReview(_ document: ReadingDocument) {
        selectedDocument = document
        readingStateStore.saveLastOpenedDate(Date(), for: document.id)
        if expandedSidebarDocumentIDs.insert(document.id).inserted {
            readingStateStore.saveExpandedSidebarDocumentIDs(expandedSidebarDocumentIDs)
        }
        activeSurface = .reader
        shouldEnsureSidebarVisibleForReview = true
    }

    func consumeEnsureSidebarVisibleForReview() {
        shouldEnsureSidebarVisibleForReview = false
    }

    func renameDocument(_ document: ReadingDocument, title: String) -> String? {
        do {
            try repository.renameDocument(document, title: title)
            objectWillChange.send()
            let updatedTitle = repository.documents.first(where: { $0.id == document.id })?.title
                ?? title.trimmingCharacters(in: .whitespacesAndNewlines)
            showStatus("Renamed to \"\(updatedTitle)\".", systemImage: "pencil")
            return nil
        } catch {
            return error.localizedDescription
        }
    }

    func updatePDFPageCount(_ pageCount: Int, for documentID: UUID) {
        guard pageCount > 0 else {
            return
        }
        if readingStateStore.loadPDFPageCount(for: documentID) == pageCount {
            return
        }
        readingStateStore.savePDFPageCount(pageCount, for: documentID)
        objectWillChange.send()
    }

    func pdfPageCount(for documentID: UUID) -> Int? {
        readingStateStore.loadPDFPageCount(for: documentID)
    }

    func document(withID id: UUID) -> ReadingDocument? {
        repository.documents.first(where: { $0.id == id })
    }

    func bookshelfSummaries() -> [BookshelfDocumentSummary] {
        var favoriteCountsByDocumentID: [UUID: Int] = [:]
        for item in repository.history where item.isFavorite {
            if let docID = item.documentID {
                favoriteCountsByDocumentID[docID, default: 0] += 1
            }
        }

        return repository.documents.map { document in
            let progress = BookshelfProgressFormatter.format(
                kind: document.kind,
                pdfPageIndex: readingStateStore.loadPDFPageIndex(for: document.id),
                pdfPageCount: readingStateStore.loadPDFPageCount(for: document.id),
                textScrollFraction: readingStateStore.loadTextScrollFraction(for: document.id)
            )
            return BookshelfDocumentSummary(
                id: document.id,
                title: document.title,
                kind: document.kind,
                wordCount: document.textMetrics.wordCount,
                createdAt: document.createdAt,
                lastOpenedAt: readingStateStore.loadLastOpenedDate(for: document.id),
                favoriteCount: favoriteCountsByDocumentID[document.id] ?? 0,
                progress: progress,
                excerpt: BookshelfExcerpt.make(from: document.textContent)
            )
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
        let clamped = max(0, pageIndex)
        readingStateStore.savePDFPageIndex(clamped, for: document.id)
        if selectedDocument?.id == document.id, currentPDFPageIndex != clamped {
            currentPDFPageIndex = clamped
        }
    }

    func jumpToPDFPage(_ pageIndex: Int) {
        guard let doc = selectedDocument, doc.kind == .pdf else {
            return
        }
        let maxIndex = pdfPageCount(for: doc.id).map { max(0, $0 - 1) } ?? Int.max
        let clamped = min(max(0, pageIndex), maxIndex)
        currentPDFPageIndex = clamped
        readingStateStore.savePDFPageIndex(clamped, for: doc.id)
        pendingPDFPageReveal = PDFPageRevealRequest(documentID: doc.id, pageIndex: clamped)
    }

    func toggleSpeak(text: String, id: String, emotionHint: String? = nil) {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            speechService.stop()
            return
        }

        if (speechService.isSpeaking && speechService.activeSpeechID == id)
            || speechService.loadingSpeechID == id {
            speechService.stop()
            return
        }

        let preferencesSnapshot = readerPreferences
        let engine = preferencesSnapshot.speechEngine
        if !engine.isOnline
            || SpeechService.hasCachedOnlineClip(
                text: trimmed,
                preferences: preferencesSnapshot,
                cache: speechAudioCache,
                emotionHint: emotionHint
            ) {
            speechService.toggleSpeak(
                text: trimmed,
                id: id,
                preferences: preferencesSnapshot,
                apiKey: nil,
                cache: speechAudioCache,
                client: speechSynthesisClient,
                emotionHint: emotionHint,
                onCacheUpdated: { [weak self] in
                    self?.refreshSpeechCacheSize()
                },
                onFallbackNotice: { [weak self] message in
                    self?.showStatus(message, systemImage: "speaker.wave.2")
                }
            )
            return
        }

        if apiKeyVaultStore.isUnlockedInMemory {
            let resolvedKey = (try? speechAPIKeyStore.effectiveKey(
                for: engine,
                providerKeyStore: apiKeyStore,
                activePresetID: activeProviderPresetID
            ))?.key
            speechService.toggleSpeak(
                text: trimmed,
                id: id,
                preferences: preferencesSnapshot,
                apiKey: resolvedKey,
                cache: speechAudioCache,
                client: speechSynthesisClient,
                emotionHint: emotionHint,
                onCacheUpdated: { [weak self] in
                    self?.refreshSpeechCacheSize()
                },
                onFallbackNotice: { [weak self] message in
                    self?.showStatus(message, systemImage: "speaker.wave.2")
                }
            )
            return
        }

        speechService.stop()
        let targetDocumentID = selectedDocument?.id
        let speechStore = speechAPIKeyStore
        let providerStore = apiKeyStore
        let activePreset = activeProviderPresetID
        Task {
            let resolvedKey: String?
            do {
                resolvedKey = try await Task.detached {
                    try speechStore.effectiveKey(
                        for: engine,
                        providerKeyStore: providerStore,
                        activePresetID: activePreset
                    )?.key
                }.value
                isKeychainAccessDenied = false
                refreshConfiguredKeyIndicatorsWithoutPrompting(resetConnectionCheck: false)
                refreshSpeechKeyStatus()
            } catch {
                if KeychainError.isAccessDenied(error) {
                    isKeychainAccessDenied = true
                    showStatus("钥匙串暂未授权，本次改用本地离线朗读（已保存的 Key 未丢失）。", systemImage: "lock.shield")
                }
                resolvedKey = nil
            }

            guard selectedDocument?.id == targetDocumentID else {
                return
            }
            speechService.toggleSpeak(
                text: trimmed,
                id: id,
                preferences: preferencesSnapshot,
                apiKey: resolvedKey,
                cache: speechAudioCache,
                client: speechSynthesisClient,
                emotionHint: emotionHint,
                onCacheUpdated: { [weak self] in
                    self?.refreshSpeechCacheSize()
                },
                onFallbackNotice: { [weak self] message in
                    self?.showStatus(message, systemImage: "speaker.wave.2")
                }
            )
        }
    }

    func stopSpeech() {
        speechService.stop()
    }

    func textScrollFraction(for document: ReadingDocument) -> Double {
        readingStateStore.loadTextScrollFraction(for: document.id) ?? 0
    }

    func updateTextScrollFraction(_ fraction: Double, for document: ReadingDocument) {
        readingStateStore.saveTextScrollFraction(fraction, for: document.id)
    }

    func isFavoritesExpanded(for documentID: UUID) -> Bool {
        expandedSidebarDocumentIDs.contains(documentID)
    }

    func toggleFavoritesExpanded(for documentID: UUID) {
        if expandedSidebarDocumentIDs.contains(documentID) {
            expandedSidebarDocumentIDs.remove(documentID)
        } else {
            expandedSidebarDocumentIDs.insert(documentID)
        }
        readingStateStore.saveExpandedSidebarDocumentIDs(expandedSidebarDocumentIDs)
    }

    func toggleRemovedSourcesExpanded() {
        isRemovedSourcesExpanded.toggle()
        readingStateStore.saveRemovedSourcesExpanded(isRemovedSourcesExpanded)
    }

    func collapseAllSidebarFavorites() {
        expandedSidebarDocumentIDs.removeAll()
        isRemovedSourcesExpanded = false
        readingStateStore.saveExpandedSidebarDocumentIDs(expandedSidebarDocumentIDs)
        readingStateStore.saveRemovedSourcesExpanded(false)
    }

    var hasAnyExpandedSidebarFavorites: Bool {
        let documentIDsWithFavorites = Set(
            repository.history.compactMap { item -> UUID? in
                guard item.isFavorite, let docID = item.documentID,
                      repository.documents.contains(where: { $0.id == docID }) else {
                    return nil
                }
                return docID
            }
        )
        let hasExpandedBook = !expandedSidebarDocumentIDs.isDisjoint(with: documentIDsWithFavorites)
        let hasOrphanedFavorites = repository.history.contains { item in
            item.isFavorite && (item.documentID == nil || sourceDocument(for: item) == nil)
        }
        return hasExpandedBook || (isRemovedSourcesExpanded && hasOrphanedFavorites)
    }

    var currentAppVersion: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "0.48.0"
    }

    var currentAppBuildNumber: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "48"
    }

    func refreshCodeSigningStatus() async {
        codeSigningStatus = await codeSigningService.detectCurrentBundleStatus()
    }

    func enablePersistentLocalSigning() {
        Task {
            await enablePersistentLocalSigningAsync()
        }
    }

    private func enablePersistentLocalSigningAsync() async {
        guard !isEnablingPersistentSigning else {
            return
        }
        guard case .localGitRepository(let repoRoot, let appBundleURL) = updateInstallationMode else {
            codeSigningMessage = "仅 Local Git build 支持一键开启升级免密保护。"
            return
        }
        isEnablingPersistentSigning = true
        codeSigningMessage = nil
        do {
            let result = try await codeSigningService.enablePersistentSigning(
                repoRoot: repoRoot,
                appBundleURL: appBundleURL
            )
            if case .readyToRelaunch(let bundleURL) = result {
                codeSigningStatus = await codeSigningService.detectCurrentBundleStatus(
                    bundle: Bundle(url: bundleURL) ?? .main
                )
                #if os(macOS)
                try DetachedAppRelauncher.relaunchAndTerminate(appBundleURL: bundleURL)
                #else
                isEnablingPersistentSigning = false
                #endif
            } else {
                isEnablingPersistentSigning = false
            }
        } catch {
            isEnablingPersistentSigning = false
            codeSigningMessage = error.localizedDescription
        }
    }

    func authorizeKeychainAccess(resumePendingExplain: Bool) {
        Task {
            await authorizeKeychainAccessAsync(resumePendingExplain: resumePendingExplain)
        }
    }

    private func authorizeKeychainAccessAsync(resumePendingExplain: Bool) async {
        guard !isAuthorizingKeychain else {
            return
        }
        isAuthorizingKeychain = true
        defer { isAuthorizingKeychain = false }

        let vaultStore = apiKeyVaultStore
        let activePresetID = activeProviderPresetID
        do {
            _ = try await Task.detached {
                try vaultStore.unlockAndMigrateIfNeeded(activePresetID: activePresetID)
            }.value
            isKeychainAccessDenied = false
            settingsErrorMessage = nil
            speechKeyErrorMessage = nil
            modelDiscoveryMessage = nil
            refreshConfiguredKeyIndicatorsWithoutPrompting(resetConnectionCheck: false)
            refreshSpeechKeyStatus()
            if explanationFailure?.kind == .keychainLocked {
                explanationFailure = nil
            }
            if case .failed(let failure) = aiConnectionCheckStatus, failure.kind == .keychainLocked {
                aiConnectionCheckStatus = .idle
            }
            clearFollowUpError()
            autoSyncModelsIfNeeded(for: selectedProviderPresetID)
            showStatus("钥匙串已解锁。", systemImage: "key.fill")
            if resumePendingExplain, !selectedText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                await explainSelectionAsync()
            }
        } catch {
            if KeychainError.isAccessDenied(error) {
                isKeychainAccessDenied = true
            } else {
                let failure = ExplanationFailure(
                    error: error,
                    configuration: activeProviderConfiguration,
                    presetID: activeProviderPresetID
                )
                if resumePendingExplain {
                    explanationFailure = failure
                } else {
                    settingsErrorMessage = failure.message
                }
            }
        }
    }

    var currentAppVersionDisplay: String {
        "\(currentAppVersion) (build \(currentAppBuildNumber))"
    }

    var updateSettingsStatusSummary: String {
        if isApplyingUpdate {
            return updateProgressMessage ?? "Updating..."
        }
        if isCheckingForUpdates {
            return "Checking..."
        }
        if let availableUpdate {
            if let latest = availableUpdate.latestVersion, latest != availableUpdate.currentVersion {
                return "Update available (\(latest))"
            }
            if availableUpdate.behindCommitCount > 0 {
                return "\(availableUpdate.behindCommitCount) new commit\(availableUpdate.behindCommitCount == 1 ? "" : "s")"
            }
            return "Update available"
        }
        if let latestUpdateCheckResult, !latestUpdateCheckResult.hasUpdate {
            return "Up to date"
        }
        if let lastCheck = updateService.preferencesStore.lastAutomaticCheckDate() {
            return "Checked \(lastCheck.formatted(date: .abbreviated, time: .shortened))"
        }
        return "Not checked yet"
    }

    func checkForUpdatesOnLaunchIfNeeded() async {
        guard !hasRunLaunchUpdateCheck else {
            return
        }
        hasRunLaunchUpdateCheck = true
        guard !isDemoMode, updateService.preferencesStore.shouldRunAutomaticCheck() else {
            return
        }
        updateService.preferencesStore.recordAutomaticCheck()
        await checkForUpdatesAsync(userInitiated: false)
    }

    func checkForUpdates(userInitiated: Bool) {
        Task {
            await checkForUpdatesAsync(userInitiated: userInitiated)
        }
    }

    func applyLocalUpdateAndRelaunch() {
        Task {
            await applyLocalUpdateAndRelaunchAsync()
        }
    }

    func localUpdateCommandString() -> String? {
        guard case .localGitRepository(let repoRoot, _) = updateInstallationMode else {
            return nil
        }
        return LocalGitUpdater.localUpdateCommand(repoRoot: repoRoot)
    }

    private func checkForUpdatesAsync(userInitiated: Bool) async {
        guard !isCheckingForUpdates, !isApplyingUpdate else {
            return
        }
        isCheckingForUpdates = true
        defer { isCheckingForUpdates = false }

        if userInitiated {
            updateErrorMessage = nil
        }

        updateInstallationMode = updateService.detectInstallationMode()

        do {
            let result = try await updateService.checkForUpdate(currentVersion: currentAppVersion)
            updateService.preferencesStore.recordAutomaticCheck(at: result.checkedAt)
            latestUpdateCheckResult = result
            availableUpdate = result.hasUpdate ? result : nil
        } catch {
            if userInitiated {
                updateErrorMessage = error.localizedDescription
            }
        }
    }

    private func applyLocalUpdateAndRelaunchAsync() async {
        guard !isApplyingUpdate, !isCheckingForUpdates else {
            return
        }

        updateInstallationMode = updateService.detectInstallationMode()
        guard case .localGitRepository = updateInstallationMode else {
            updateErrorMessage = AppUpdateError.notLocalGitInstallation.localizedDescription
            return
        }

        isApplyingUpdate = true
        updateErrorMessage = nil
        updateProgressMessage = "Preparing update..."

        let desktopLauncherURL = FileManager.default.homeDirectoryForCurrentUser.appending(path: "Desktop/MurMur Reader")
        let hasDesktopLauncher = FileManager.default.fileExists(atPath: desktopLauncherURL.path)
            || (try? FileManager.default.destinationOfSymbolicLink(atPath: desktopLauncherURL.path)) != nil

        do {
            let result = try await updateService.applyLocalUpdate(refreshDesktopAlias: hasDesktopLauncher) { message in
                Task { @MainActor in
                    self.updateProgressMessage = message
                }
            }
            switch result {
            case .alreadyUpToDate:
                isApplyingUpdate = false
                updateProgressMessage = nil
                availableUpdate = nil
                if var latest = latestUpdateCheckResult {
                    latest.hasUpdate = false
                    latest.behindCommitCount = 0
                    latest.changeSummaries = []
                    latest.checkedAt = Date()
                    latestUpdateCheckResult = latest
                }
                showStatus("Already up to date.", systemImage: "checkmark.circle")
            case .readyToRelaunch(let appBundleURL):
                updateProgressMessage = "Relaunching MurMur Reader..."
                #if os(macOS)
                try DetachedAppRelauncher.relaunchAndTerminate(appBundleURL: appBundleURL)
                #else
                isApplyingUpdate = false
                updateProgressMessage = nil
                #endif
            }
        } catch {
            isApplyingUpdate = false
            updateProgressMessage = nil
            updateErrorMessage = error.localizedDescription
        }
    }

    func updateSelection(text: String, context: String, sourceAnchor: SourceAnchor? = nil) {
        let guardResult = SelectionSizeGuard().result(for: text)
        if guardResult.isTooLarge {
            rejectOversizedSelection(guardResult)
            return
        }

        let didChangeSelection = selectedText != text || surroundingContext != context
        let hasNonEmptySelection = !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        selectedText = text
        surroundingContext = context
        currentSourceAnchor = hasNonEmptySelection ? sourceAnchor : nil
        explanationFailure = nil
        if didChangeSelection || hasNonEmptySelection {
            pendingTextReveal = nil
            pendingPDFPageReveal = nil
        }
        if didChangeSelection {
            if speechService.activeSpeechID == "selection" || speechService.loadingSpeechID == "selection" {
                speechService.stop()
            }
            explanation = nil
            historyDetailItemID = nil
            latestSavedLookup = nil
            clearFollowUpError()
        }
    }

    func rejectOversizedSelection(_ result: SelectionSizeGuardResult) {
        if speechService.activeSpeechID == "selection" || speechService.loadingSpeechID == "selection" {
            speechService.stop()
        }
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
        testAndActivateSelectedProvider()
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
        if historyDetailItemID != item.id && (speechService.isSpeaking || speechService.loadingSpeechID != nil) {
            speechService.stop()
        }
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
        historyDetailOpenToken = UUID()
        clearFollowUpError()
    }

    func showCurrentExplanation() {
        if historyDetailItemID != nil,
           (speechService.activeSpeechID?.hasPrefix("note-") == true || speechService.loadingSpeechID?.hasPrefix("note-") == true) {
            speechService.stop()
        }
        historyDetailPrefersFavoritesFilter = false
        historyDetailItemID = nil
        clearFollowUpError()
    }

    static let maxFollowUpsPerItem = 10

    func askFollowUp(question: String, for item: LookupHistoryItem) {
        let trimmedQuestion = question.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedQuestion.isEmpty else {
            return
        }
        guard askingFollowUpItemID == nil else {
            return
        }
        guard item.followUps.count < Self.maxFollowUpsPerItem else {
            return
        }

        let targetItemID = item.id
        let targetPresetID = activeProviderPresetID
        let targetConfiguration = activeProviderConfiguration
        let itemDocument = item.documentID.flatMap { docID in
            repository.documents.first { $0.id == docID }
        }
        let usesPreview = !hasSavedActiveAPIKey && (isDemoMode || DemoHarness.isDemoDocument(itemDocument))

        askingFollowUpItemID = targetItemID
        clearFollowUpError()

        let request = FollowUpRequest(
            selectedText: item.selectedText,
            surroundingContext: item.surroundingContext,
            explanationSummary: item.explanationSummary,
            grammarNotes: item.grammarNotes,
            naturalExpressionNotes: item.naturalExpressionNotes,
            previousTurns: item.followUps,
            question: trimmedQuestion,
            documentKind: item.documentKind
        )

        Task {
            defer {
                if askingFollowUpItemID == targetItemID {
                    askingFollowUpItemID = nil
                }
            }

            do {
            let store = apiKeyStore
            let apiKey: String
            if usesPreview {
                apiKey = ""
            } else {
                apiKey = try await Task.detached {
                    try store.readKey(forPresetID: targetPresetID, activePresetID: targetPresetID) ?? ""
                }.value
                isKeychainAccessDenied = false
                refreshConfiguredKeyIndicatorsWithoutPrompting(resetConnectionCheck: false)
            }
                let client: any AIClient = usesPreview
                    ? previewAIClient
                    : aiClientFactory(targetConfiguration)
                let answer = try await client.askFollowUp(request, apiKey: apiKey)
                let turn = ExplanationFollowUp(question: trimmedQuestion, answer: answer)
                try repository.appendFollowUp(turn, toHistoryItemID: targetItemID)
                objectWillChange.send()
            } catch {
                if KeychainError.isAccessDenied(error) {
                    isKeychainAccessDenied = true
                }
                let activeNoteID = historyDetailItemID ?? latestSavedLookup?.id
                guard activeNoteID == targetItemID else {
                    return
                }
                let failureKind = ExplanationFailureKind(error: error)
                followUpErrorNeedsSettings = (failureKind == .missingAPIKey || failureKind == .requestFailed || failureKind == .system)
                let diagnostic = AIProviderDiagnostics.diagnose(
                    error,
                    configuration: targetConfiguration,
                    presetID: targetPresetID
                )
                followUpErrorMessage = diagnostic.summary
            }
        }
    }

    func deleteFollowUp(_ followUp: ExplanationFollowUp, from item: LookupHistoryItem) {
        do {
            try repository.deleteFollowUp(id: followUp.id, fromHistoryItemID: item.id)
            objectWillChange.send()
            showStatus("Follow-up note removed.", systemImage: "trash")
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func clearFollowUpError() {
        followUpErrorMessage = nil
        followUpErrorNeedsSettings = false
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
            if speechService.activeSpeechID?.hasPrefix("note-\(item.id.uuidString)") == true
                || speechService.loadingSpeechID?.hasPrefix("note-\(item.id.uuidString)") == true {
                speechService.stop()
            }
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

    func deleteDocument(_ document: ReadingDocument) {
        do {
            let deletedWasSelected = selectedDocument?.id == document.id
            try repository.deleteDocument(document)
            readingStateStore.removeDocumentState(for: document.id)
            coverThumbnailService.invalidate(documentID: document.id)
            if expandedSidebarDocumentIDs.remove(document.id) != nil {
                readingStateStore.saveExpandedSidebarDocumentIDs(expandedSidebarDocumentIDs)
            }
            if deletedWasSelected {
                speechService.stop()
                selectedDocument = repository.documents.first
                readingStateStore.saveLastSelectedDocumentID(selectedDocument?.id)
                clearSelection()
            }
            if repository.documents.isEmpty {
                activeSurface = .bookshelf
            }
            showStatus("Removed \"\(document.title)\" from Library.", systemImage: "trash")
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func deleteSelectedDocument() {
        guard let selectedDocument else {
            return
        }
        deleteDocument(selectedDocument)
    }

    private func importFilesAsync(_ urls: [URL], openInReaderWhenFinished: Bool) async {
        guard !urls.isEmpty, !isImporting else {
            return
        }

        isImporting = true
        defer {
            isImporting = false
            importProgressText = nil
        }

        var importedDocuments: [ReadingDocument] = []
        var duplicateDocuments: [ReadingDocument] = []
        var lastCleaningResult: ScreenshotTextCleaningResult?
        var lastPDFExtractionResult: PDFTextExtractionResult?
        var failedMessages: [String] = []

        for (index, url) in urls.enumerated() {
            importProgressText = urls.count > 1
                ? "Importing \(index + 1) of \(urls.count)..."
                : "Importing \(url.lastPathComponent)..."

            do {
                switch try await importSingleFile(url) {
                case .duplicate(let existing):
                    duplicateDocuments.append(existing)
                case .imported(let document, let cleaningResult, let pdfExtractionResult):
                    importedDocuments.append(document)
                    lastCleaningResult = cleaningResult
                    lastPDFExtractionResult = pdfExtractionResult
                }
            } catch {
                failedMessages.append(error.localizedDescription)
            }
        }

        let targetDocument = importedDocuments.last ?? duplicateDocuments.last
        if openInReaderWhenFinished, let targetDocument {
            selectedDocument = targetDocument
            clearSelection()
            refreshAIServiceStatus()
            activeSurface = .reader
        } else if !openInReaderWhenFinished, selectedDocument == nil, let targetDocument {
            selectedDocument = targetDocument
            clearSelection()
            refreshAIServiceStatus()
        }

        if urls.count == 1 {
            if let document = importedDocuments.first {
                importFeedback = .imported(
                    document: document,
                    cleaningResult: lastCleaningResult,
                    pdfExtractionResult: lastPDFExtractionResult
                )
            } else if let existing = duplicateDocuments.first {
                if openInReaderWhenFinished {
                    showStatus("Already imported — switched to existing document.", systemImage: "doc.badge.ellipsis")
                } else {
                    showStatus("Already in Library: \"\(existing.title)\".", systemImage: "doc.badge.ellipsis")
                }
            } else if let errorText = failedMessages.first {
                errorMessage = errorText
            }
        } else {
            var parts: [String] = []
            if !importedDocuments.isEmpty {
                parts.append("Imported \(importedDocuments.count) \(importedDocuments.count == 1 ? "document" : "documents")")
            }
            if !duplicateDocuments.isEmpty {
                parts.append("\(duplicateDocuments.count) already in Library")
            }
            if !failedMessages.isEmpty {
                parts.append("\(failedMessages.count) failed")
            }
            if !parts.isEmpty {
                showStatus(
                    parts.joined(separator: " · ") + ".",
                    systemImage: importedDocuments.isEmpty ? "doc.badge.ellipsis" : "checkmark.circle"
                )
            }
            if !failedMessages.isEmpty {
                errorMessage = failedMessages.joined(separator: "\n")
            }
        }
    }

    private enum SingleImportOutcome {
        case duplicate(ReadingDocument)
        case imported(ReadingDocument, ScreenshotTextCleaningResult?, PDFTextExtractionResult?)
    }

    private func importSingleFile(_ url: URL) async throws -> SingleImportOutcome {
        let didAccess = url.startAccessingSecurityScopedResource()
        defer {
            if didAccess {
                url.stopAccessingSecurityScopedResource()
            }
        }

        let kind = kind(for: url)
        if let fileSize = try? FileManager.default.attributesOfItem(atPath: url.path)[.size] as? Int,
           let existing = repository.findExistingImport(
               originalFileName: url.lastPathComponent,
               fileSize: fileSize,
               kind: kind
           ) {
            return .duplicate(existing)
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
        return .imported(document, textCleaningResult, pdfExtractionResult)
    }

    private func explainSelectionAsync() async {
        guard !isExplaining else {
            return
        }

        let trimmed = selectedText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            explanationFailure = ExplanationFailure(
                kind: .emptySelection,
                message: "Please select text in the reader first."
            )
            return
        }

        let targetDocument = selectedDocument
        let targetSelection = trimmed
        let targetContext = surroundingContext
        let targetAnchor = currentSourceAnchor
        let targetPresetID = activeProviderPresetID
        let targetConfiguration = activeProviderConfiguration
        let usesPreview = aiServiceStatus.usesPreviewExplanations

        isExplaining = true
        explanationFailure = nil
        defer { isExplaining = false }

        do {
            let store = apiKeyStore
            let apiKey: String
            if usesPreview {
                apiKey = ""
            } else {
                apiKey = try await Task.detached {
                    try store.readKey(forPresetID: targetPresetID, activePresetID: targetPresetID) ?? ""
                }.value
            }
            if !usesPreview {
                isKeychainAccessDenied = false
                refreshConfiguredKeyIndicatorsWithoutPrompting(resetConnectionCheck: false)
            }
            let request = LookupRequest(
                selectedText: targetSelection,
                surroundingContext: targetContext,
                documentKind: targetDocument?.kind ?? .text,
                sourceAnchor: targetAnchor
            )
            let client: any AIClient = usesPreview
                ? previewAIClient
                : aiClientFactory(targetConfiguration)
            let result = try await client.explain(request, apiKey: apiKey)
            let savedLookup = try repository.recordLookup(document: targetDocument, request: request, result: result)
            let isStillViewingTarget = (selectedDocument?.id == targetDocument?.id)
                && (selectedText.trimmingCharacters(in: .whitespacesAndNewlines) == targetSelection)
            if isStillViewingTarget {
                explanation = result
                historyDetailPrefersFavoritesFilter = false
                historyDetailItemID = nil
                latestSavedLookup = savedLookup
            }
            showStatus("Explanation saved to History.", systemImage: "checkmark.circle.fill")
        } catch {
            if KeychainError.isAccessDenied(error) {
                isKeychainAccessDenied = true
            }
            let isStillViewingTarget = (selectedDocument?.id == targetDocument?.id)
                && (selectedText.trimmingCharacters(in: .whitespacesAndNewlines) == targetSelection)
            if isStillViewingTarget {
                explanationFailure = ExplanationFailure(
                    error: error,
                    configuration: targetConfiguration,
                    presetID: targetPresetID
                )
            }
        }
    }

    private func testAndActivateSelectedProviderAsync(generation: UUID) async {
        settingsErrorMessage = nil
        aiConnectionCheckStatus = .checking

        let targetPresetID = selectedProviderPresetID
        let draftConfig = providerConfigurationDraft.normalized
        let replacementKey = APIKeyDraftPolicy.replacementKey(from: apiKeyDraft)

        do {
            _ = try draftConfig.endpointURL()
            let store = apiKeyStore
            let activePreset = activeProviderPresetID
            let candidateKey: String
            if let replacementKey {
                candidateKey = replacementKey
            } else {
                candidateKey = try await Task.detached {
                    (try store.readKey(forPresetID: targetPresetID, activePresetID: activePreset)) ?? ""
                }.value
                isKeychainAccessDenied = false
                refreshConfiguredKeyIndicatorsWithoutPrompting(resetConnectionCheck: false)
            }
            guard !candidateKey.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
                throw AIClientError.missingAPIKey
            }

            let ping = try await aiClientFactory(draftConfig).testConnection(apiKey: candidateKey)

            guard !Task.isCancelled, connectionTestGeneration == generation else {
                return
            }

            // Commit replacement key and activate ONLY after handshake succeeds so a failing test
            // neither pollutes Keychain with a rejected key nor breaks an already-active provider.
            if let replacementKey {
                let saveStore = apiKeyStore
                let activePreset = activeProviderPresetID
                try await Task.detached {
                    try saveStore.saveKey(replacementKey, forPresetID: targetPresetID, activePresetID: activePreset)
                }.value
                isKeychainAccessDenied = false
                if selectedProviderPresetID == targetPresetID {
                    apiKeyDraft = ""
                }
            }

            providerPresetMemory.remember(draftConfig, for: targetPresetID)
            persistedPresetMemory = providerPresetMemory
            activeProviderConfiguration = draftConfig
            activeProviderPresetID = targetPresetID
            hasSavedActiveAPIKey = true
            savedPresetIDsWithKeys.insert(targetPresetID)
            if selectedProviderPresetID == targetPresetID {
                providerConfigurationDraft = draftConfig
                hasSavedAPIKey = true
            }
            providerSettingsStore.save(
                activeProviderConfiguration,
                presetMemory: providerPresetMemory,
                selectedPresetID: activeProviderPresetID
            )
            aiServiceStatus = AIServiceStatus.make(
                isDemoMode: isDemoMode,
                isPreviewDocument: DemoHarness.isDemoDocument(selectedDocument),
                apiKey: candidateKey
            )
            refreshSpeechKeyStatus()

            if selectedProviderPresetID == targetPresetID {
                aiConnectionCheckStatus = .passed(Date(), latencyMilliseconds: ping.latencyMilliseconds)
                autoSyncModelsIfNeeded(for: targetPresetID)
            }
            let providerTitle = AIProviderPreset.preset(id: targetPresetID)?.title ?? draftConfig.displayIdentity.providerName
            showStatus(
                replacementKey != nil
                    ? "Saved key and connected to \(providerTitle) · \(ping.latencyMilliseconds) ms"
                    : "Connected to \(providerTitle) · \(ping.latencyMilliseconds) ms",
                systemImage: "checkmark.seal"
            )
        } catch is CancellationError {
            return
        } catch let urlError as URLError where urlError.code == .cancelled {
            return
        } catch {
            if KeychainError.isAccessDenied(error) {
                isKeychainAccessDenied = true
            }
            guard !Task.isCancelled,
                  connectionTestGeneration == generation,
                  selectedProviderPresetID == targetPresetID else {
                return
            }
            aiConnectionCheckStatus = .failed(
                ExplanationFailure(error: error, configuration: draftConfig, presetID: targetPresetID)
            )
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
        speechService.stop()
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
        clearFollowUpError()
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

    var aiPathSummary: String {
        let configuration = activeProviderConfiguration.normalized
        let identity = providerDisplayIdentity
        switch aiServiceStatus.mode {
        case .live:
            if isKeychainAccessDenied {
                return "Locked · \(identity.providerName)"
            }
            return "Live · \(identity.providerName) · \(configuration.model)"
        case .demo:
            return "Preview · Demo"
        case .preview:
            return "Preview · Sample"
        case .missingKey:
            return "Not connected · \(identity.providerName)"
        }
    }

    var activeSettingsFooterSummary: String {
        let configuration = activeProviderConfiguration.normalized
        let identity = providerDisplayIdentity
        if hasSavedActiveAPIKey {
            return configuration.model.isEmpty
                ? identity.providerName
                : "\(identity.providerName) · \(configuration.model)"
        }
        if isDemoMode {
            return "Demo Preview (\(identity.providerName))"
        }
        return "\(identity.providerName) (Needs Key)"
    }

    var aiPathDetail: String {
        let configuration = activeProviderConfiguration.normalized
        let identity = providerDisplayIdentity
        switch aiServiceStatus.mode {
        case .live, .missingKey:
            return "\(identity.connectionProtocol) · \(configuration.endpointKind.title) · \(configuration.redactedEndpointSummary)"
        case .demo, .preview:
            return "No network request until a key is saved."
        }
    }

    var providerDisplayIdentity: AIProviderDisplayIdentity {
        Self.displayIdentity(for: activeProviderConfiguration, presetID: activeProviderPresetID)
    }

    var draftProviderDisplayIdentity: AIProviderDisplayIdentity {
        Self.displayIdentity(for: providerConfigurationDraft, presetID: selectedProviderPresetID)
    }

    var draftAIServiceStatus: AIServiceStatus {
        AIServiceStatus.make(
            isDemoMode: isDemoMode,
            isPreviewDocument: DemoHarness.isDemoDocument(selectedDocument),
            apiKey: hasSavedAPIKey ? "saved" : ""
        )
    }

    private static func displayIdentity(
        for configuration: AIProviderConfiguration,
        presetID: String
    ) -> AIProviderDisplayIdentity {
        let normalized = configuration.normalized
        let preset = AIProviderPreset.preset(id: presetID)
            ?? AIProviderPreset.matchingPreset(for: normalized)
        return AIProviderDisplayIdentity(
            providerName: preset.title,
            connectionProtocol: normalized.providerKind.title,
            presetID: preset.id
        )
    }

    @discardableResult
    private func persistInspectorDraft(activate: Bool) throws -> String {
        let normalizedDraft = providerConfigurationDraft.normalized
        providerConfigurationDraft = normalizedDraft
        let targetPresetID = selectedProviderPresetID
        providerPresetMemory.remember(normalizedDraft, for: targetPresetID)
        _ = try normalizedDraft.endpointURL()

        let hasKey: Bool
        if let replacementKey = APIKeyDraftPolicy.replacementKey(from: apiKeyDraft) {
            try apiKeyStore.saveKey(replacementKey, forPresetID: targetPresetID, activePresetID: activeProviderPresetID)
            isKeychainAccessDenied = false
            apiKeyDraft = ""
            hasKey = true
        } else {
            hasKey = apiKeyStore.hasConfiguredKeyWithoutPrompting(
                forPresetID: targetPresetID,
                activePresetID: activeProviderPresetID
            )
        }

        let statusKeyMarker = hasKey ? "saved" : ""
        hasSavedAPIKey = hasKey
        if hasKey {
            savedPresetIDsWithKeys.insert(targetPresetID)
        } else {
            savedPresetIDsWithKeys.remove(targetPresetID)
        }

        if activate {
            activeProviderConfiguration = normalizedDraft
            activeProviderPresetID = targetPresetID
            hasSavedActiveAPIKey = hasKey
            aiServiceStatus = AIServiceStatus.make(
                isDemoMode: isDemoMode,
                isPreviewDocument: DemoHarness.isDemoDocument(selectedDocument),
                apiKey: statusKeyMarker
            )
        } else if targetPresetID == activeProviderPresetID {
            hasSavedActiveAPIKey = hasKey
            aiServiceStatus = AIServiceStatus.make(
                isDemoMode: isDemoMode,
                isPreviewDocument: DemoHarness.isDemoDocument(selectedDocument),
                apiKey: statusKeyMarker
            )
        }

        providerSettingsStore.save(
            activeProviderConfiguration,
            presetMemory: providerPresetMemory,
            selectedPresetID: activeProviderPresetID
        )
        persistedPresetMemory = providerPresetMemory
        return statusKeyMarker
    }

    private func rememberCurrentProviderDraft() {
        let preset = AIProviderPreset.preset(id: selectedProviderPresetID)
            ?? AIProviderPreset.matchingPreset(for: providerConfigurationDraft)
        providerPresetMemory.remember(providerConfigurationDraft.normalized, for: preset.id)
        selectedProviderPresetID = preset.id
    }

    private func refreshConfiguredKeyIndicatorsWithoutPrompting(resetConnectionCheck: Bool) {
        let index = apiKeyVaultStore.bootstrapIndexWithoutPrompting(activePresetID: activeProviderPresetID)
        savedPresetIDsWithKeys = index.configuredProviderPresetIDs
        let activeHasKey = index.configuredProviderPresetIDs.contains(activeProviderPresetID)
        let draftHasKey = index.configuredProviderPresetIDs.contains(selectedProviderPresetID)
        hasSavedActiveAPIKey = activeHasKey
        hasSavedAPIKey = draftHasKey
        aiServiceStatus = AIServiceStatus.make(
            isDemoMode: isDemoMode,
            isPreviewDocument: DemoHarness.isDemoDocument(selectedDocument),
            apiKey: activeHasKey ? "saved" : ""
        )
        if resetConnectionCheck {
            aiConnectionCheckStatus = .idle
        }
    }

    private func refreshAIServiceStatus() {
        refreshConfiguredKeyIndicatorsWithoutPrompting(resetConnectionCheck: true)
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

#if os(macOS)
enum DetachedAppRelauncher {
    @MainActor
    static func relaunchAndTerminate(appBundleURL: URL) throws {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/bin/sh")
        process.arguments = [
            "-c",
            "trap '' HUP; old_pid=\"$1\"; app_path=\"$2\"; i=0; while [ \"$i\" -lt 50 ]; do if ! kill -0 \"$old_pid\" 2>/dev/null; then break; fi; sleep 0.1; i=$((i + 1)); done; sleep 0.2; open \"$app_path\"",
            "_",
            "\(ProcessInfo.processInfo.processIdentifier)",
            appBundleURL.path
        ]
        process.standardInput = FileHandle.nullDevice
        process.standardOutput = FileHandle.nullDevice
        process.standardError = FileHandle.nullDevice
        try process.run()
        NSApplication.shared.terminate(nil)
    }
}
#endif

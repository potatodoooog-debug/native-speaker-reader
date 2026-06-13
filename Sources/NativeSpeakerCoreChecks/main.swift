import Foundation
import NativeSpeakerCore

@main
struct NativeSpeakerCoreChecks {
    @MainActor
    static func main() async throws {
        try lookupRequestKeepsSelectionAndContextSeparate()
        try explanationResultIsCodable()
        try textMetricsCountsWordsAndCharacters()
        try suggestedTitleUsesFirstMeaningfulLine()
        try responsesParserReadsTopLevelOutputText()
        try responsesParserReadsNestedContentText()
        try generatedTextParserExtractsFencedJSON()
        try generatedTextParserFallsBackToProse()
        try explanationPromptTemplateUsesCoachingContract()
        try screenshotTextCleanerRemovesSocialNoise()
        try screenshotTextCleanerKeepsPlainOCRText()
        try providerConfigurationBuildsEndpoints()
        try providerPresetsProvideSafeConnectionDefaults()
        try providerDisplayIdentityUsesPresetName()
        try providerPresetMemoryKeepsSeparateConfigurations()
        try providerDiagnosticsGiveActionableSuggestions()
        try apiKeyDraftPolicyKeepsSavedKeyForEmptyDraft()
        try providerSettingsStorePersistsSharedFile()
        try providerSettingsStorePersistsPresetMemory()
        try providerSettingsStorePersistsSelectedPreset()
        try providerSettingsStoreReadsLegacyConfigurationFile()
        try providerSettingsStoreMigratesDefaultsToSharedFile()
        try providerSettingsStoreMigratesLegacyAppDefaultsToSharedFile()
        try await openAIClientRedactsAPIKeysInErrorMessages()
        try await chatCompletionsClientParsesStructuredJSON()
        try await previewClientReturnsStructuredExplanation()
        try fileStoreCopiesIntoImportsDirectory()
        try textDocumentPersistsAcrossRepositoryInstances()
        try lookupRecordingReturnsNewestHistoryItem()
        try deletingHistoryItemPersists()
        try deletingImportedDocumentRemovesStoredFile()
        try corruptDatabaseIsMovedAside()
        print("NativeSpeakerCoreChecks passed.")
    }

    private static func lookupRequestKeepsSelectionAndContextSeparate() throws {
        let request = LookupRequest(
            selectedText: "I am down for it.",
            surroundingContext: "A: Want to grab coffee later? B: I am down for it.",
            documentKind: .text
        )

        try check(request.selectedText == "I am down for it.", "Selection changed unexpectedly.")
        try check(request.surroundingContext.contains("grab coffee"), "Context was not preserved.")
        try check(request.documentKind == .text, "Document kind changed unexpectedly.")
    }

    private static func explanationResultIsCodable() throws {
        let result = ExplanationResult(
            chineseExplanation: "这里表示愿意参加。",
            grammarAnalysis: "be down for something 是口语表达。",
            usageScenarios: ["朋友邀约", "轻松答应某事"],
            keyPhrases: ["be down for"],
            naturalExpressionNotes: "口语、自然、轻松。"
        )

        let data = try JSONEncoder().encode(result)
        let decoded = try JSONDecoder().decode(ExplanationResult.self, from: data)
        try check(decoded == result, "ExplanationResult failed Codable round trip.")
    }

    private static func textMetricsCountsWordsAndCharacters() throws {
        let metrics = TextMetrics.analyze("  I'm down for it.  ")

        try check(metrics.wordCount == 4, "TextMetrics counted \(metrics.wordCount) words, expected 4.")
        try check(metrics.characterCount == 16, "TextMetrics counted \(metrics.characterCount) characters, expected 16.")
    }

    private static func suggestedTitleUsesFirstMeaningfulLine() throws {
        let title = ReadingTextTitle.suggestedTitle(from: "\n\n  The first useful line has the title.  \nSecond line.")

        try check(title == "The first useful line has the title.", "Suggested title was \(title).")
    }

    private static func responsesParserReadsTopLevelOutputText() throws {
        let data = """
        {
          "output_text": "{\\"chineseExplanation\\":\\"这里表示可以接受。\\",\\"grammarAnalysis\\":\\"be fine with 表示接受或不反对。\\",\\"usageScenarios\\":[\\"协商安排\\"],\\"keyPhrases\\":[\\"be fine with\\"],\\"naturalExpressionNotes\\":\\"语气温和。\\"}"
        }
        """.data(using: .utf8)!

        let result = try ExplanationResultParser.parseResponsesData(data)

        try check(result.keyPhrases == ["be fine with"], "Top-level output_text was not parsed.")
    }

    private static func responsesParserReadsNestedContentText() throws {
        let data = """
        {
          "output": [
            {
              "type": "message",
              "content": [
                {
                  "type": "output_text",
                  "text": "{\\"chineseExplanation\\":\\"表示不用担心。\\",\\"grammarAnalysis\\":\\"No worries 是固定口语表达。\\",\\"usageScenarios\\":[\\"回应道歉\\"],\\"keyPhrases\\":[\\"No worries\\"],\\"naturalExpressionNotes\\":\\"自然、轻松。\\"}"
                }
              ]
            }
          ]
        }
        """.data(using: .utf8)!

        let result = try ExplanationResultParser.parseResponsesData(data)

        try check(result.chineseExplanation == "表示不用担心。", "Nested content text was not parsed.")
    }

    private static func generatedTextParserExtractsFencedJSON() throws {
        let result = try ExplanationResultParser.parseGeneratedText(
            """
            ```json
            {
              "chineseExplanation": "表示愿意参加。",
              "grammarAnalysis": "be down for 是口语表达。",
              "usageScenarios": ["朋友邀约"],
              "keyPhrases": ["be down for"],
              "naturalExpressionNotes": "口语、轻松。"
            }
            ```
            """
        )

        try check(result.keyPhrases == ["be down for"], "Fenced JSON was not parsed.")
    }

    private static func generatedTextParserFallsBackToProse() throws {
        let result = try ExplanationResultParser.parseGeneratedText("This is a plain explanation.")

        try check(result.chineseExplanation == "This is a plain explanation.", "Prose fallback changed explanation text.")
        try check(result.grammarAnalysis.contains("prose"), "Prose fallback did not mark grammar analysis.")
    }

    private static func explanationPromptTemplateUsesCoachingContract() throws {
        let request = LookupRequest(
            selectedText: "It is not about saying something brilliant.",
            surroundingContext: "Small talk is often misunderstood. It is not about saying something brilliant.",
            documentKind: .text
        )
        let prompt = ExplanationPromptTemplate.makePrompt(for: request)

        try check(prompt.contains("senior English reading coach"), "Prompt should define the tutor role.")
        try check(prompt.contains("Required quality template"), "Prompt should include the quality template.")
        try check(prompt.contains("literal meaning, real contextual meaning, tone"), "Prompt should require contextual meaning and tone.")
        try check(prompt.contains("reusable English phrases or chunks"), "Prompt should ask for reusable review chunks.")
        try check(prompt.contains("Do not wrap it in Markdown"), "Prompt should reject Markdown wrapping.")
        try check(prompt.contains(request.selectedText), "Prompt should include selected text.")
        try check(prompt.contains(request.surroundingContext), "Prompt should include surrounding context.")
    }

    private static func screenshotTextCleanerRemovesSocialNoise() throws {
        let rawText = """
        Home
        For you
        Following
        Maya Chen
        @maya_chen
        Here's the part most learners miss:
        small talk is not about saying something brilliant.
        It's about giving the other person something easy to respond to.
        12
        48
        3.2K Views
        Reply
        Repost
        Like
        Share
        Translate post
        """
        let result = ScreenshotTextCleaner().clean(rawText)

        try check(result.detectedSocialScreenshot, "Social screenshot should be detected.")
        try check(result.didClean, "Social screenshot cleaner should remove UI noise.")
        try check(result.feedbackSummary?.contains("UI noise") == true, "Cleanup feedback summary should explain social UI cleanup.")
        try check(result.text.contains("small talk is not about saying something brilliant."), "Cleaner removed tweet body.")
        try check(result.text.contains("something easy to respond to."), "Cleaner removed continuation text.")
        try check(!result.text.localizedCaseInsensitiveContains("For you"), "Cleaner kept navigation text.")
        try check(!result.text.localizedCaseInsensitiveContains("Translate post"), "Cleaner kept action text.")
        try check(!result.text.localizedCaseInsensitiveContains("3.2K Views"), "Cleaner kept interaction metrics.")
    }

    private static func screenshotTextCleanerKeepsPlainOCRText() throws {
        let rawText = """
        Native speakers use context
        to make meaning clear.
        Reading practice improves when one sentence
        makes the next sentence easier.
        """
        let result = ScreenshotTextCleaner().clean(rawText)

        try check(!result.detectedSocialScreenshot, "Plain OCR text should not be treated as a social screenshot.")
        try check(result.text.contains("Native speakers use context"), "Plain OCR headline was removed.")
        try check(result.text.contains("makes the next sentence easier."), "Plain OCR body was removed.")
        try check(result.removedLineCount == 0, "Plain OCR text should not remove content lines.")
    }

    private static func providerConfigurationBuildsEndpoints() throws {
        let responses = AIProviderConfiguration(
            providerKind: .openAICompatible,
            endpointKind: .responses,
            baseURL: "https://proxy.example/v1/",
            model: "custom-model"
        )
        let responsesURL = try responses.endpointURL()
        try check(responsesURL.absoluteString == "https://proxy.example/v1/responses", "Responses endpoint URL was not built correctly.")

        let chat = AIProviderConfiguration(
            providerKind: .openAICompatible,
            endpointKind: .chatCompletions,
            baseURL: "https://proxy.example/v1/chat/completions",
            model: "custom-model"
        )
        let chatURL = try chat.endpointURL()
        try check(chatURL.absoluteString == "https://proxy.example/v1/chat/completions", "Chat endpoint URL should not duplicate path.")
    }

    private static func providerPresetsProvideSafeConnectionDefaults() throws {
        try check(AIProviderPreset.all.map(\.id) == [
            "openai",
            "openai-compatible-custom",
            "deepseek",
            "kimi-moonshot",
            "minimax",
            "glm-zhipu"
        ], "Provider presets changed order or identity unexpectedly.")

        try check(AIProviderPreset.openAI.configuration == .defaultOpenAI, "OpenAI preset should use the default OpenAI configuration.")
        try check(AIProviderPreset.custom.requiresManualConnectionDetails, "Custom preset should reveal manual connection fields.")
        try check(AIProviderPreset.custom.configuration.baseURL.isEmpty, "Custom preset should not invent a Base URL.")
        try check(AIProviderPreset.custom.configuration.model.isEmpty, "Custom preset should not invent a model.")
        try check(AIProviderPreset.deepSeek.configuration.endpointKind == .chatCompletions, "DeepSeek should default to Chat Completions.")
        try check(AIProviderPreset.deepSeek.configuration.baseURL == "https://api.deepseek.com", "DeepSeek Base URL changed unexpectedly.")
        try check(AIProviderPreset.kimi.configuration.baseURL == "https://api.moonshot.ai/v1", "Kimi Base URL changed unexpectedly.")
        try check(AIProviderPreset.minimax.configuration.baseURL == "https://api.minimax.io/v1", "MiniMax Base URL changed unexpectedly.")
        try check(AIProviderPreset.glmZhipu.configuration.baseURL == "https://open.bigmodel.cn/api/paas/v4/", "GLM Base URL changed unexpectedly.")

        let matchedDeepSeek = AIProviderPreset.matchingPreset(for: AIProviderConfiguration(
            providerKind: .openAICompatible,
            endpointKind: .chatCompletions,
            baseURL: "https://api.deepseek.com/",
            model: "deepseek-chat"
        ))
        try check(matchedDeepSeek == .deepSeek, "DeepSeek preset was not matched from saved Base URL.")

        let matchedCustom = AIProviderPreset.matchingPreset(for: AIProviderConfiguration(
            providerKind: .openAICompatible,
            endpointKind: .responses,
            baseURL: "https://proxy.example/v1",
            model: "custom-model"
        ))
        try check(matchedCustom == .custom, "Unknown compatible provider should fall back to Custom.")
    }

    private static func providerDisplayIdentityUsesPresetName() throws {
        let configuration = AIProviderConfiguration(
            providerKind: .openAICompatible,
            endpointKind: .chatCompletions,
            baseURL: "https://api.moonshot.ai/v1",
            model: "kimi-k2.6"
        )
        let identity = configuration.displayIdentity

        try check(identity.providerName == "Kimi / Moonshot", "Provider identity should show the preset name.")
        try check(identity.connectionProtocol == "OpenAI-compatible", "Provider identity should keep the connection protocol.")
    }

    private static func providerPresetMemoryKeepsSeparateConfigurations() throws {
        var memory = AIProviderPresetMemory()
        let customConfiguration = AIProviderConfiguration(
            providerKind: .openAICompatible,
            endpointKind: .responses,
            baseURL: "https://custom-gateway.example/v1",
            model: "private-model"
        )
        let kimiConfiguration = AIProviderConfiguration(
            providerKind: .openAICompatible,
            endpointKind: .chatCompletions,
            baseURL: AIProviderPreset.kimi.configuration.baseURL,
            model: "kimi-custom-model"
        )

        memory.remember(customConfiguration, for: AIProviderPreset.custom.id)
        memory.remember(kimiConfiguration, for: AIProviderPreset.kimi.id)

        try check(memory.configuration(for: .custom) == customConfiguration, "Custom memory should restore its own connection details.")
        try check(memory.configuration(for: .kimi) == kimiConfiguration, "Kimi memory should restore its edited model.")
        try check(memory.configuration(for: .deepSeek) == AIProviderPreset.deepSeek.configuration, "Unedited presets should keep their safe defaults.")
    }

    private static func providerDiagnosticsGiveActionableSuggestions() throws {
        let kimiConfiguration = AIProviderPreset.kimi.configuration
        let missingKey = AIProviderDiagnostics.diagnose(
            AIClientError.missingAPIKey,
            configuration: kimiConfiguration
        )
        try check(missingKey.title == "Missing API Key", "Missing key diagnostic title changed.")
        try check(
            missingKey.suggestions.contains(where: { $0.contains("Kimi / Moonshot") }),
            "Missing key diagnostic should name the selected provider."
        )
        try check(
            missingKey.suggestions.contains(where: { $0.contains("Check Connection") }),
            "Missing key diagnostic should guide the user to Check Connection."
        )

        let rejectedKey = AIProviderDiagnostics.diagnose(
            AIClientError.requestFailed(401, "Incorrect API key or unauthorized account."),
            configuration: kimiConfiguration
        )
        try check(rejectedKey.title == "API Key or Account Rejected", "401 should point to key or account access.")
        try check(
            rejectedKey.suggestions.contains(where: { $0.contains(kimiConfiguration.model) }),
            "Rejected key diagnostic should mention model access."
        )

        let missingModel = AIProviderDiagnostics.diagnose(
            AIClientError.requestFailed(404, "Model does not exist."),
            configuration: kimiConfiguration
        )
        try check(missingModel.title == "Model or Endpoint Not Found", "404 should point to model or endpoint.")
        try check(
            missingModel.suggestions.contains(where: { $0.contains(kimiConfiguration.model) }),
            "Missing model diagnostic should include the configured model."
        )

        let apiTypeMismatch = AIProviderDiagnostics.diagnose(
            AIClientError.requestFailed(400, "Unsupported responses request shape."),
            configuration: kimiConfiguration
        )
        try check(apiTypeMismatch.title == "API Type May Not Match", "400 unsupported request should point to API type.")
        try check(
            apiTypeMismatch.suggestions.contains(where: { $0.contains("Chat Completions") }),
            "API type diagnostic should suggest Chat Completions for compatible providers."
        )

        let busyProvider = AIProviderDiagnostics.diagnose(
            AIClientError.requestFailed(429, "Rate limit exceeded."),
            configuration: kimiConfiguration
        )
        try check(busyProvider.title == "Provider Temporarily Unavailable", "429 should point to provider availability.")
        try check(
            busyProvider.suggestions.contains(where: { $0.contains("shorter text selection") }),
            "Busy provider diagnostic should suggest reducing request size."
        )

        let networkProblem = AIProviderDiagnostics.diagnose(
            URLError(.cannotFindHost),
            configuration: kimiConfiguration
        )
        try check(networkProblem.title == "Network or Base URL Problem", "DNS failure should point to network or Base URL.")
        try check(
            networkProblem.suggestions.contains(where: { $0.contains("Base URL") }),
            "Network diagnostic should mention Base URL."
        )

        let customConfiguration = AIProviderPreset.custom.configuration
        let incompleteSetup = AIProviderDiagnostics.diagnose(
            AIClientError.invalidConfiguration("Add a Base URL for the selected AI provider."),
            configuration: customConfiguration
        )
        try check(incompleteSetup.title == "Provider Setup Incomplete", "Invalid configuration should point to setup.")
        try check(
            incompleteSetup.suggestions.contains(where: { $0.contains("Base URL") })
                && incompleteSetup.suggestions.contains(where: { $0.contains("model name") }),
            "Incomplete custom setup should mention both Base URL and model name."
        )
    }

    private static func apiKeyDraftPolicyKeepsSavedKeyForEmptyDraft() throws {
        try check(APIKeyDraftPolicy.replacementKey(from: "") == nil, "Empty API key draft should keep the saved key.")
        try check(APIKeyDraftPolicy.replacementKey(from: "   \n") == nil, "Whitespace API key draft should keep the saved key.")
        try check(APIKeyDraftPolicy.replacementKey(from: "  provider-key  ") == "provider-key", "Non-empty API key draft should be trimmed for replacement.")
    }

    private static func providerSettingsStorePersistsSharedFile() throws {
        let root = try makeTemporaryRoot()
        defer { try? FileManager.default.removeItem(at: root) }

        let fileURL = root.appending(path: "AIProviderConfiguration.json")
        let defaultsSuiteName = "NativeSpeakerCoreChecks-\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: defaultsSuiteName)!
        defer {
            defaults.removePersistentDomain(forName: defaultsSuiteName)
        }

        let store = AIProviderSettingsStore(defaults: defaults, fileURL: fileURL)
        let configuration = AIProviderConfiguration(
            providerKind: .openAICompatible,
            endpointKind: .chatCompletions,
            baseURL: "https://proxy.example/v1",
            model: "custom-chat-model"
        )

        store.save(configuration)

        try check(FileManager.default.fileExists(atPath: fileURL.path), "Provider settings file was not written.")
        try check(store.load() == configuration, "Provider settings did not round-trip from the shared file.")
    }

    private static func providerSettingsStorePersistsPresetMemory() throws {
        let root = try makeTemporaryRoot()
        defer { try? FileManager.default.removeItem(at: root) }

        let fileURL = root.appending(path: "AIProviderConfiguration.json")
        let defaultsSuiteName = "NativeSpeakerCoreChecks-\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: defaultsSuiteName)!
        defer {
            defaults.removePersistentDomain(forName: defaultsSuiteName)
        }

        let store = AIProviderSettingsStore(defaults: defaults, fileURL: fileURL)
        var memory = AIProviderPresetMemory()
        let customConfiguration = AIProviderConfiguration(
            providerKind: .openAICompatible,
            endpointKind: .responses,
            baseURL: "https://custom.example/v1",
            model: "custom-model"
        )
        memory.remember(customConfiguration, for: AIProviderPreset.custom.id)

        store.save(AIProviderPreset.kimi.configuration, presetMemory: memory)

        try check(store.load() == AIProviderPreset.kimi.configuration, "Active provider configuration did not persist.")
        try check(
            store.loadPresetMemory().configuration(for: .custom) == customConfiguration,
            "Custom preset memory did not round-trip."
        )
    }

    private static func providerSettingsStorePersistsSelectedPreset() throws {
        let root = try makeTemporaryRoot()
        defer { try? FileManager.default.removeItem(at: root) }

        let fileURL = root.appending(path: "AIProviderConfiguration.json")
        let defaultsSuiteName = "NativeSpeakerCoreChecks-\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: defaultsSuiteName)!
        defer {
            defaults.removePersistentDomain(forName: defaultsSuiteName)
        }

        let store = AIProviderSettingsStore(defaults: defaults, fileURL: fileURL)
        let editedKimiConfiguration = AIProviderConfiguration(
            providerKind: .openAICompatible,
            endpointKind: .chatCompletions,
            baseURL: "https://team-gateway.example/kimi",
            model: "kimi-through-gateway"
        )

        store.save(
            editedKimiConfiguration,
            presetMemory: AIProviderPresetMemory(),
            selectedPresetID: AIProviderPreset.kimi.id
        )

        try check(
            store.loadSelectedPresetID(matching: editedKimiConfiguration) == AIProviderPreset.kimi.id,
            "Selected preset ID should survive even when the edited Base URL no longer matches the preset default."
        )
    }

    private static func providerSettingsStoreReadsLegacyConfigurationFile() throws {
        let root = try makeTemporaryRoot()
        defer { try? FileManager.default.removeItem(at: root) }

        let fileURL = root.appending(path: "AIProviderConfiguration.json")
        let defaultsSuiteName = "NativeSpeakerCoreChecks-\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: defaultsSuiteName)!
        defer {
            defaults.removePersistentDomain(forName: defaultsSuiteName)
        }

        let legacyConfiguration = AIProviderConfiguration(
            providerKind: .openAICompatible,
            endpointKind: .chatCompletions,
            baseURL: "https://legacy-file.example/v1",
            model: "legacy-file-model"
        )
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        try JSONEncoder().encode(legacyConfiguration).write(to: fileURL, options: [.atomic])

        let store = AIProviderSettingsStore(defaults: defaults, fileURL: fileURL)

        try check(store.load() == legacyConfiguration, "Legacy provider configuration file was not loaded.")
        try check(store.loadPresetMemory() == AIProviderPresetMemory(), "Legacy provider file should start with empty preset memory.")
    }

    private static func providerSettingsStoreMigratesDefaultsToSharedFile() throws {
        let root = try makeTemporaryRoot()
        defer { try? FileManager.default.removeItem(at: root) }

        let fileURL = root.appending(path: "AIProviderConfiguration.json")
        let defaultsSuiteName = "NativeSpeakerCoreChecks-\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: defaultsSuiteName)!
        defer {
            defaults.removePersistentDomain(forName: defaultsSuiteName)
        }

        let configuration = AIProviderConfiguration(
            providerKind: .openAICompatible,
            endpointKind: .responses,
            baseURL: "https://legacy.example/v1",
            model: "legacy-model"
        )
        let data = try JSONEncoder().encode(configuration)
        defaults.set(data, forKey: AIProviderSettingsStore.defaultsKey)

        let store = AIProviderSettingsStore(defaults: defaults, fileURL: fileURL)

        try check(store.load() == configuration, "Provider settings did not migrate from UserDefaults.")
        try check(FileManager.default.fileExists(atPath: fileURL.path), "Migrated provider settings were not written to the shared file.")
    }

    private static func providerSettingsStoreMigratesLegacyAppDefaultsToSharedFile() throws {
        let root = try makeTemporaryRoot()
        defer { try? FileManager.default.removeItem(at: root) }

        let fileURL = root.appending(path: "AIProviderConfiguration.json")
        let defaultsSuiteName = "NativeSpeakerCoreChecks-\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: defaultsSuiteName)!
        let legacySuiteName = "NativeSpeakerCoreChecks-Legacy-\(UUID().uuidString)"
        let legacyDefaults = UserDefaults(suiteName: legacySuiteName)!
        defer {
            defaults.removePersistentDomain(forName: defaultsSuiteName)
            legacyDefaults.removePersistentDomain(forName: legacySuiteName)
        }

        let configuration = AIProviderConfiguration(
            providerKind: .openAICompatible,
            endpointKind: .chatCompletions,
            baseURL: "https://legacy-app.example/v1",
            model: "legacy-app-model"
        )
        let data = try JSONEncoder().encode(configuration)
        legacyDefaults.set(data, forKey: AIProviderSettingsStore.defaultsKey)

        let store = AIProviderSettingsStore(
            defaults: defaults,
            fileURL: fileURL,
            legacyDefaults: [legacyDefaults]
        )

        try check(store.load() == configuration, "Provider settings did not migrate from legacy app defaults.")
        try check(FileManager.default.fileExists(atPath: fileURL.path), "Legacy app provider settings were not written to the shared file.")
    }

    private static func openAIClientRedactsAPIKeysInErrorMessages() async throws {
        let responseBody = """
        {
          "error": {
            "message": "Incorrect API key provided: sk-test************************************abcd.",
            "type": "invalid_request_error",
            "code": "invalid_api_key"
          }
        }
        """.data(using: .utf8)!
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [StubURLProtocol.self]
        let session = URLSession(configuration: configuration)
        StubURLProtocol.handler = { request in
            try check(request.value(forHTTPHeaderField: "Authorization") == "Bearer sk-test", "Authorization header was not set.")
            let response = HTTPURLResponse(
                url: request.url!,
                statusCode: 401,
                httpVersion: nil,
                headerFields: ["Content-Type": "application/json"]
            )!
            return (response, responseBody)
        }

        let client = OpenAIResponsesClient(
            endpoint: URL(string: "https://example.invalid/v1/responses")!,
            session: session
        )

        do {
            _ = try await client.explain(
                LookupRequest(
                    selectedText: "No worries.",
                    surroundingContext: "A: Sorry I am late. B: No worries.",
                    documentKind: .text
                ),
                apiKey: "sk-test"
            )
            throw CheckFailure("OpenAI client did not throw for a 401 response.")
        } catch let error as AIClientError {
            guard case .requestFailed(_, let message) = error else {
                throw CheckFailure("Expected requestFailed, got \(error).")
            }
            try check(!message.contains("sk-test"), "Error message leaked an API key prefix.")
            try check(message.contains("[redacted API key]"), "Error message did not include the redaction marker.")
        }
    }

    private static func chatCompletionsClientParsesStructuredJSON() async throws {
        let body = """
        {
          "choices": [
            {
              "message": {
                "role": "assistant",
                "content": "{\\"chineseExplanation\\":\\"表示不用担心。\\",\\"grammarAnalysis\\":\\"No worries 是固定表达。\\",\\"usageScenarios\\":[\\"回应道歉\\"],\\"keyPhrases\\":[\\"No worries\\"],\\"naturalExpressionNotes\\":\\"自然、轻松。\\"}"
              }
            }
          ]
        }
        """.data(using: .utf8)!
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [StubURLProtocol.self]
        let session = URLSession(configuration: configuration)
        StubURLProtocol.handler = { request in
            try check(request.url?.absoluteString == "https://example.invalid/v1/chat/completions", "Chat completions endpoint was not used.")
            let response = HTTPURLResponse(
                url: request.url!,
                statusCode: 200,
                httpVersion: nil,
                headerFields: ["Content-Type": "application/json"]
            )!
            return (response, body)
        }

        let client = OpenAIResponsesClient(
            configuration: AIProviderConfiguration(
                providerKind: .openAICompatible,
                endpointKind: .chatCompletions,
                baseURL: "https://example.invalid/v1",
                model: "custom-chat-model"
            ),
            session: session
        )
        let result = try await client.explain(
            LookupRequest(
                selectedText: "No worries.",
                surroundingContext: "A: Sorry I am late. B: No worries.",
                documentKind: .text
            ),
            apiKey: "proxy-key"
        )

        try check(result.keyPhrases == ["No worries"], "Chat completions result was not parsed.")
    }

    private static func previewClientReturnsStructuredExplanation() async throws {
        let client = PreviewAIClient()
        let result = try await client.explain(
            LookupRequest(
                selectedText: "No worries.",
                surroundingContext: "A: Sorry I am late. B: No worries.",
                documentKind: .text
            ),
            apiKey: ""
        )

        try check(!result.chineseExplanation.isEmpty, "Preview explanation was empty.")
        try check(!result.grammarAnalysis.isEmpty, "Preview grammar analysis was empty.")
        try check(!result.usageScenarios.isEmpty, "Preview usage scenarios were empty.")
        try check(result.usageScenarios.count >= 2, "Preview explanation should include multiple usage scenarios.")
        try check(result.naturalExpressionNotes.contains("常见误区"), "Preview explanation should include a learner-facing caution.")
    }

    private static func fileStoreCopiesIntoImportsDirectory() throws {
        let root = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString, directoryHint: .isDirectory)
        defer { try? FileManager.default.removeItem(at: root) }

        let store = FileStore(rootDirectory: root)
        let source = root.appending(path: "Example Text.txt")
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        try "hello".write(to: source, atomically: true, encoding: .utf8)

        let copied = try store.copyIntoImports(source)

        try check(FileManager.default.fileExists(atPath: copied.path), "Copied file does not exist.")
        try check(copied.lastPathComponent.hasSuffix(".txt"), "Copied file extension was not preserved.")
    }

    @MainActor
    private static func textDocumentPersistsAcrossRepositoryInstances() throws {
        let root = try makeTemporaryRoot()
        defer { try? FileManager.default.removeItem(at: root) }

        let store = FileStore(rootDirectory: root)
        let repository = LocalReadingRepository(fileStore: store)

        let document = try repository.addTextDocument(title: "  ", text: "A short passage.")
        try check(document.title == "Untitled Text", "Empty text document title was not normalized.")
        try check(repository.documents.count == 1, "Text document was not inserted.")

        let reloadedRepository = LocalReadingRepository(fileStore: store)
        try check(reloadedRepository.documents.count == 1, "Persisted document was not reloaded.")
        try check(
            reloadedRepository.documents.first?.textContent == "A short passage.",
            "Reloaded document text changed unexpectedly."
        )
    }

    @MainActor
    private static func lookupRecordingReturnsNewestHistoryItem() throws {
        let root = try makeTemporaryRoot()
        defer { try? FileManager.default.removeItem(at: root) }

        let repository = LocalReadingRepository(fileStore: FileStore(rootDirectory: root))
        let document = try repository.addTextDocument(title: "Sample", text: "No worries.")
        let request = LookupRequest(
            selectedText: "No worries.",
            surroundingContext: "A: Sorry I am late. B: No worries.",
            documentKind: .text
        )
        let result = ExplanationResult(
            chineseExplanation: "表示不用担心。",
            grammarAnalysis: "固定口语表达。",
            usageScenarios: ["回应道歉"],
            keyPhrases: ["No worries"],
            naturalExpressionNotes: "自然、轻松。"
        )

        let item = try repository.recordLookup(document: document, request: request, result: result)

        try check(repository.history.first?.id == item.id, "recordLookup did not return the newest history item.")
        try check(item.documentID == document.id, "Recorded lookup did not keep the source document ID.")
    }

    @MainActor
    private static func deletingHistoryItemPersists() throws {
        let root = try makeTemporaryRoot()
        defer { try? FileManager.default.removeItem(at: root) }

        let repository = LocalReadingRepository(fileStore: FileStore(rootDirectory: root))
        let document = try repository.addTextDocument(title: "Sample", text: "No worries.")
        let request = LookupRequest(
            selectedText: "No worries.",
            surroundingContext: "A: Sorry I am late. B: No worries.",
            documentKind: .text
        )
        let result = ExplanationResult(
            chineseExplanation: "表示不用担心。",
            grammarAnalysis: "固定口语表达。",
            usageScenarios: ["回应道歉"],
            keyPhrases: ["No worries"],
            naturalExpressionNotes: "自然、轻松。"
        )

        let first = try repository.recordLookup(document: document, request: request, result: result)
        _ = try repository.recordLookup(document: document, request: request, result: result)

        try repository.deleteHistoryItem(first)

        try check(repository.history.count == 1, "History item was not deleted.")
        try check(!repository.history.contains(where: { $0.id == first.id }), "Deleted history item is still present.")

        let reloadedRepository = LocalReadingRepository(fileStore: FileStore(rootDirectory: root))
        try check(!reloadedRepository.history.contains(where: { $0.id == first.id }), "Deleted history item persisted after reload.")
    }

    @MainActor
    private static func deletingImportedDocumentRemovesStoredFile() throws {
        let root = try makeTemporaryRoot()
        defer { try? FileManager.default.removeItem(at: root) }

        let store = FileStore(rootDirectory: root)
        let sourceURL = root.appending(path: "Sample.pdf")
        try "PDF placeholder".write(to: sourceURL, atomically: true, encoding: .utf8)

        let repository = LocalReadingRepository(fileStore: store)
        let document = try repository.addImportedDocument(
            title: "Sample",
            kind: .pdf,
            text: "Extracted text",
            originalURL: sourceURL
        )

        guard let fileName = document.fileName else {
            throw CheckFailure("Imported document did not keep its stored file name.")
        }

        let importedURL = try store.importedFileURL(named: fileName)
        try check(FileManager.default.fileExists(atPath: importedURL.path), "Imported file was not copied.")

        try repository.deleteDocument(document)

        try check(repository.documents.isEmpty, "Imported document was not deleted.")
        try check(!FileManager.default.fileExists(atPath: importedURL.path), "Imported file was not deleted.")
    }

    @MainActor
    private static func corruptDatabaseIsMovedAside() throws {
        let root = try makeTemporaryRoot()
        defer { try? FileManager.default.removeItem(at: root) }

        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        let databaseURL = root.appending(path: "Library.json")
        try "{ not valid json".write(to: databaseURL, atomically: true, encoding: .utf8)

        let repository = LocalReadingRepository(fileStore: FileStore(rootDirectory: root))

        try check(repository.documents.isEmpty, "Corrupt database should load with empty documents.")
        try check(repository.history.isEmpty, "Corrupt database should load with empty history.")
        try check(!FileManager.default.fileExists(atPath: databaseURL.path), "Corrupt database was not moved aside.")

        let backups = try FileManager.default.contentsOfDirectory(
            at: root,
            includingPropertiesForKeys: nil
        ).filter { url in
            url.lastPathComponent.hasPrefix("Library.corrupt-") && url.pathExtension == "json"
        }

        try check(backups.count == 1, "Corrupt database backup count was \(backups.count), expected 1.")
    }

    private static func check(_ condition: @autoclosure () -> Bool, _ message: String) throws {
        if !condition() {
            throw CheckFailure(message)
        }
    }

    private static func makeTemporaryRoot() throws -> URL {
        let root = FileManager.default.temporaryDirectory
            .appending(path: "NativeSpeakerCoreChecks-\(UUID().uuidString)", directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        return root
    }
}

private struct CheckFailure: Error, CustomStringConvertible {
    let description: String

    init(_ description: String) {
        self.description = description
    }
}

private final class StubURLProtocol: URLProtocol {
    nonisolated(unsafe) static var handler: ((URLRequest) throws -> (HTTPURLResponse, Data))?

    override class func canInit(with request: URLRequest) -> Bool {
        true
    }

    override class func canonicalRequest(for request: URLRequest) -> URLRequest {
        request
    }

    override func startLoading() {
        guard let handler = Self.handler else {
            client?.urlProtocol(self, didFailWithError: CheckFailure("Missing StubURLProtocol handler."))
            return
        }

        do {
            let (response, data) = try handler(request)
            client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
            client?.urlProtocol(self, didLoad: data)
            client?.urlProtocolDidFinishLoading(self)
        } catch {
            client?.urlProtocol(self, didFailWithError: error)
        }
    }

    override func stopLoading() {}
}

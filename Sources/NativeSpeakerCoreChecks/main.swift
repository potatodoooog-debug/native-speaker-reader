import AppKit
import CryptoKit
import Foundation
import NativeSpeakerCore
import PDFKit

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
        try screenshotTextCleanerRemovesVideoCommentNoise()
        try screenshotTextCleanerKeepsVideoDescriptionText()
        try screenshotTextCleanerKeepsPlainOCRText()
        try screenshotTextCleanerKeepsOrdinaryAppScreenshotText()
        try pdfSelectionTextCleanerRepairsLeadingITextLayerArtifacts()
        try pdfSelectionTextCleanerDoesNotRewriteOrdinaryAcronyms()
        try pdfSelectionPayloadKeepsContextAroundRawArtifact()
        try pdfSelectionPayloadUsesLocalPageContextBeforeFullBook()
        try selectionSizeGuardAllowsReasonableSelections()
        try selectionSizeGuardRejectsAccidentalSelectAll()
        try providerConfigurationBuildsEndpoints()
        try providerPresetsProvideSafeConnectionDefaults()
        try providerDisplayIdentityUsesPresetName()
        try providerPresetMemoryKeepsSeparateConfigurations()
        try providerDiagnosticsGiveActionableSuggestions()
        try providerRegistryCoversAllPresetsRegionsAndHealsLegacyDeepSeek()
        try await anthropicMessagesAdapterFormatsHeadersAndParsesExplainFollowUpAndPing()
        try await lightweightConnectionPingSucceedsForResponsesChatAndReasoningModels()
        try await modelDiscoveryClientFetchesFiltersAndNormalizesModels()
        try chineseDiagnosticsClassify402Region401Model400AndExposeRedactedRawDetail()
        try speechAPIKeyStoreSharesBothOpenAIAndGeminiProviderKeysSafely()
        try aiValidationAndLegacyConfigurationRemainBackwardsCompatible()
        try apiKeyDraftPolicyKeepsSavedKeyForEmptyDraft()
        try providerSettingsStorePersistsSharedFile()
        try providerSettingsStorePersistsPresetMemory()
        try providerSettingsStorePersistsSelectedPreset()
        try providerSettingsStoreReadsLegacyConfigurationFile()
        try providerSettingsStoreMigratesDefaultsToSharedFile()
        try providerSettingsStoreMigratesLegacyAppDefaultsToSharedFile()
        try providerAPIKeyStoreIsolatesKeysByPreset()
        try providerAPIKeyStoreMigratesLegacyKeyOnceToActivePreset()
        try providerAPIKeyStorePreservesLegacyKeyIfMigrationSaveFails()
        try providerAPIKeyStoreRejectsEmptyOrWhitespaceKey()
        try readingDocumentCachesTextMetricsAndPreservesCodableFormat()
        try readingStateStorePersistsLastSelectedDocument()
        try readingStateStorePersistsPDFPageIndex()
        try readingStateStoreKeepsIndependentTextScrollFractions()
        try readingStateStorePersistsSidebarExpansionState()
        try bookshelfQueryFiltersByKindAndSearchText()
        try bookshelfQuerySortsByRecentlyReadAddedFavoritesAndTitle()
        try bookshelfProgressFormatterFormatsPDFAndTextProgress()
        try readingStateStorePersistsBookshelfMetadataAndPreferences()
        try repositoryRenamesDocumentAndRejectsEmptyTitle()
        try deletingDocumentRemovesCachedThumbnail()
        try readerPreferencesPersistsAndClampsFontSize()
        try historyQueryFiltersByScopeDocumentAndSearchText()
        try historyClipboardFormatterProducesCleanReadableNote()
        try floatingSelectionPlacementHandlesAboveFlipFallbackAndClamping()
        try libraryAndHistorySchemasRemainUnchangedAfterR85Preferences()
        try offlineSpeechTextNormalizerCollapsesElongatedInterjectionsSafely()
        try wavEncoderBuildsValidRIFFHeaderForPCM24kHz()
        try speechAudioCacheStoresHitsEvictsLRUAndClears()
        try speechAPIKeyStoreIsolatesEnginesAndReusesOpenAIKeySafely()
        try await onlineSpeechSynthesisClientFormatsRequestsAndRedactsErrors()
        try await followUpPersistsBackwardsCompatiblyAndIntegratesSearchAndClipboard()
        try readerPreferencesSpeechFieldsRoundTripWithoutBreakingTypographyReset()
        try semanticVersionComparesReleaseAndPrereleaseVersions()
        try appUpdateEnvironmentDetectsLocalGitAndStandaloneModes()
        try await localGitUpdaterChecksBehindCountAndDirtyState()
        try await localGitUpdaterBlocksApplyWhenWorkingTreeIsDirty()
        try await localGitUpdaterBuildsBeforePackagingAndAbortsOnBuildFailure()
        try await githubReleaseUpdaterParsesNewerReleaseAndTreats404AsUpToDate()
        try updatePreferencesStoreEnforces24HourCooldown()
        try sourceAnchorCodableRoundTrip()
        try sourceAnchorRejectsInvalidTextRanges()
        try pdfSourceAnchorRoundTrip()
        try await pdfTextExtractorReportsTextLayer()
        try await pdfTextExtractorReportsOCRFallback()
        try await openAIClientRedactsAPIKeysInErrorMessages()
        try await chatCompletionsClientParsesStructuredJSON()
        try await previewClientReturnsStructuredExplanation()
        try fileStoreCopiesIntoImportsDirectory()
        try findExistingImportDetectsDuplicatePDF()
        try textDocumentPersistsAcrossRepositoryInstances()
        try lookupRecordingReturnsNewestHistoryItem()
        try legacyHistoryWithoutSourceAnchorDecodes()
        try favoriteTogglePersists()
        try deletingHistoryItemPersists()
        try deletingImportedDocumentRemovesStoredFile()
        try corruptDatabaseIsMovedAside()
        try await thinkingBlocksAndPresetIDDiagnosticsAndLoadBalancer502Guard()
        try twoGroupRegistryUpdatesDefaultsLocksProtocolsAndHealsDataDrivenAliases()
        try modelCatalogCachePersistsChatAndTTSModelsMatchesBaseURLAndRespectsTTL()
        try await modelDiscoveryClientSplitsChatAndTTSAndFiltersImageVideoLiveModels()
        try unsupportedModel400DiagnosticClassifiesCorrectlyAndSuggestsDefaultModel()
        try await openSpeechModelAndVoiceDecoupleGenderFromStyleAndTargetGemini38FlashLite()
        try readerPreferencesOpenSpeechFieldsDecodeLegacyJSONAndPreserveTypographyReset()
        try workspaceLayoutCalculatorHandlesAllVisibilityModesAndHalfScreen720WithoutOverflow()
        try workspaceLayoutCalculator2ColumnDragPreservesHiddenColumnProportion()
        try await geminiTTSRequestUsesVerbatimTextAndStructuredSpeechMetadata()
        try await geminiTTSOmitsSpeechMetadataForLegacy25AndRetriesOn400SchemaRejection()
        try speechAudioCacheInvalidatesLegacyGeminiKeyWhilePreservingOtherEngines()
        try apiKeyVaultColdStartAndSettingsCheckTriggerZeroDecryptReads()
        try apiKeyVaultMigratesLegacyScatteredKeysOnceAndCachesInMemory()
        try apiKeyVaultPreservesBadgesAndUnreadLegacyKeysWhenAccessDenied()
        try apiKeyVaultNeverOverwritesExistingLockedVaultOnSaveOrDelete()
        try aiProviderDiagnosticsClassifiesKeychainDeniedClearlyInPlainChinese()
        try await localCodeSigningServiceDetectsIdentityPriorityAndResignContract()
        try apiKeyVaultRejectsCorruptVaultRecoversMissingIndexAndCleansGhostLegacyBadges()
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

    private static func screenshotTextCleanerRemovesVideoCommentNoise() throws {
        let rawText = """
        M
        N
        @fmonproductions 9 months ago
        To be fair, Walt is dressed up looking like some undercover cop who would go and ask "I'd like to buy some drugs"
        3801
        22 ¾0€
        @markomaric2056 11 months ago
        Walter looks like an average tournament poker player.
        3810
        10 ·0E
        "My real name is McGill". Should be a back story about that ..
        4801
        44 ÷05
        @notknalp6121 7 months ago
        The first 30 seconds feels like your custom character appearing in a cutscene with a story character
        1038
        з÷0ą
        """
        let result = ScreenshotTextCleaner().clean(rawText)

        try check(result.detectedSocialScreenshot, "Video comment screenshot should be detected.")
        try check(result.didClean, "Video comment cleaner should remove UI noise.")
        try check(result.text.contains("To be fair, Walt is dressed up"), "Cleaner removed first comment body.")
        try check(result.text.contains("average tournament poker player"), "Cleaner removed second comment body.")
        try check(result.text.contains("My real name is McGill"), "Cleaner removed short quoted comment body.")
        try check(result.text.contains("custom character appearing in a cutscene"), "Cleaner removed fourth comment body.")
        try check(!result.text.contains("@fmonproductions"), "Cleaner kept username metadata.")
        try check(!result.text.contains("3801"), "Cleaner kept standalone like count.")
        try check(!result.text.contains("22 ¾0€"), "Cleaner kept OCR interaction noise.")
        try check(!result.text.contains("з÷0ą"), "Cleaner kept reply-count OCR noise.")
    }

    private static func screenshotTextCleanerKeepsVideoDescriptionText() throws {
        let rawText = """
        Walt Meets Saul Goodman For The First Time | Breaking Bad (Bob Odenkirk)
        CITY
        Action City •
        12.951ŻiT*
        3 1.25
        →$·
        1R17
        *Fat
        1,850,917 7J€ 2025#7F8B #BreakingBad #BobOdenkirk #ActionCity
        Walt (Bryan Cranston), disguised and desperate, visits flashy criminal lawyer Saul Goodman (Bob Odenkirk) for help with Badger's arrest - kicking off one of TV's most iconic partnerships.
        Season 2, Episode 8: "Better Call Saul"
        *Watch Breaking Bad Now: http://AAN.SonyPictures.com/BreakingBad
        Some of the links above are affiliate links; we may earn a small commission if you click through and make a purchase.
        3 Breaking Bad chronicles the transformation of Walter White from a high school chemistry teacher to a feared drug kingpin.
        i) Catch Every Epic Moment & Subscribe HERE: D/ @action-city
        1 @action-city
        #ActionCity #BreakingBad #BobOdenkirk
        Under the guise of an elderly relative, a client seeks to keep their associate quiet by bribing Action City's Saul Goodman to stop assisting the DEA.
        TOTATO
        """
        let result = ScreenshotTextCleaner().clean(rawText)

        try check(result.detectedSocialScreenshot, "Video description screenshot should be detected.")
        try check(result.didClean, "Video description cleaner should remove obvious UI noise.")
        try check(result.text.contains("Walt Meets Saul Goodman"), "Cleaner removed video title.")
        try check(result.text.contains("visits flashy criminal lawyer Saul Goodman"), "Cleaner removed video description.")
        try check(result.text.contains("Season 2, Episode 8"), "Cleaner removed episode metadata.")
        try check(result.text.contains("affiliate links"), "Cleaner removed readable disclosure text.")
        try check(result.text.contains("#ActionCity #BreakingBad #BobOdenkirk"), "Cleaner removed hashtags.")
        try check(!result.text.contains("3 1.25"), "Cleaner kept button OCR noise.")
        try check(!result.text.contains("→$·"), "Cleaner kept short OCR symbol noise.")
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

    private static func screenshotTextCleanerKeepsOrdinaryAppScreenshotText() throws {
        let rawText = """
        Custom instructions
        Give Codex extra instructions and context for all tasks on this host. Learn more
        # Global rules for codex
        ## Operating principles- Prefer small, reviewable diffs. Avoid sweeping refactors
        unless explicitly requested. - Before editing, identify the file(s) to change and
        state the plan in 3-6 bullets. - Never invent APIs, configs, or file paths.
        ## Safety and secrets- Never paste secrets, tokens, private keys,. env values, or
        credentials into code or logs.- If a task requires secrets, ask me to provide them
        via environment variables. - Do not add analytics, telemetry, or network calls
        unless I ask.
        Save
        """
        let result = ScreenshotTextCleaner().clean(rawText)

        try check(!result.detectedSocialScreenshot, "Ordinary app screenshot should not be detected as social/video.")
        try check(result.text.contains("Custom instructions"), "Cleaner removed app screenshot heading.")
        try check(result.text.contains("Never invent APIs"), "Cleaner removed app screenshot body.")
        try check(result.text.contains("Save"), "Ordinary app screenshot should remain close to raw OCR.")
        try check(result.removedLineCount == 0, "Ordinary app screenshot should not remove lines.")
    }

    private static func pdfSelectionTextCleanerRepairsLeadingITextLayerArtifacts() throws {
        let cleaner = PDFSelectionTextCleaner()

        try check(
            cleaner.clean(#""Tt wasn't his fault.""#) == #""It wasn't his fault.""#,
            "PDF selection cleaner should repair quoted Tt to It."
        )
        try check(
            cleaner.clean(#""T'm a longshoreman.""#) == #""I'm a longshoreman.""#,
            "PDF selection cleaner should repair quoted T'm to I'm."
        )
        try check(
            cleaner.clean("“T’m a longshoreman.”") == "“I’m a longshoreman.”",
            "PDF selection cleaner should repair curly quoted T’m to I’m."
        )
        try check(
            cleaner.clean(#""IT mean really too.""#) == #""I mean really too.""#,
            "PDF selection cleaner should repair quoted IT before lowercase words to I."
        )
        try check(
            cleaner.clean(#""T said yes.""#) == #""I said yes.""#,
            "PDF selection cleaner should repair quoted T said to I said."
        )
        try check(
            cleaner.clean("""
            a
            "T'm a longshoreman."
            """) == #""I'm a longshoreman.""#,
            "PDF selection cleaner should remove stray leading glyph before a quoted first-person artifact."
        )
        try check(
            cleaner.clean("""
            a
            “T’m a longshoreman.”
            """) == "“I’m a longshoreman.”",
            "PDF selection cleaner should repair the manual sample with a stray leading glyph before curly quoted T’m."
        )
        try check(
            cleaner.clean("""
            “What do you do?”
            a
            “T’m a longshoreman.”
            “No, I mean really.”
            “IT mean really too.”
            """) == """
            “What do you do?”
            “I’m a longshoreman.”
            “No, I mean really.”
            “I mean really too.”
            """,
            "PDF selection cleaner should remove a standalone leading glyph inside a multi-line quoted selection."
        )
        try check(
            cleaner.clean("No, Tt wasn't his fault.") == "No, Tt wasn't his fault.",
            "PDF selection cleaner should not rewrite mid-sentence Tt."
        )
        try check(
            cleaner.clean("No, T said yes.") == "No, T said yes.",
            "PDF selection cleaner should not rewrite mid-sentence T said."
        )
    }

    private static func pdfSelectionTextCleanerDoesNotRewriteOrdinaryAcronyms() throws {
        let cleaner = PDFSelectionTextCleaner()

        try check(
            cleaner.clean("IT support was busy.") == "IT support was busy.",
            "PDF selection cleaner should not rewrite unquoted IT acronyms."
        )
        try check(
            cleaner.clean(#""IT Support was busy.""#) == #""IT Support was busy.""#,
            "PDF selection cleaner should not rewrite IT before uppercase words."
        )
        try check(
            cleaner.clean("""
            a
            regular sentence starts here.
            """) == """
            a
            regular sentence starts here.
            """,
            "PDF selection cleaner should not remove ordinary leading a lines."
        )
        try check(
            cleaner.clean("""
            First selected line.
            a
            regular sentence starts here.
            """) == """
            First selected line.
            a
            regular sentence starts here.
            """,
            "PDF selection cleaner should not remove ordinary standalone a lines inside a multi-line selection."
        )
    }

    private static func pdfSelectionPayloadKeepsContextAroundRawArtifact() throws {
        let documentText = """
        Opening page material that should not become the explanation context.

        Before the important passage, the couple were already tense.
        "T said yes."
        After the important passage, the room went quiet.
        """

        let payload = PDFSelectionPayloadBuilder().payload(
            rawSelection: #""T said yes.""#,
            documentText: documentText,
            contextRadius: 80
        )

        try check(payload.selectedText == #""I said yes.""#, "PDF payload should expose the cleaned selected text.")
        try check(payload.surroundingContext.contains(#""I said yes.""#), "PDF payload context should use the cleaned artifact.")
        try check(payload.surroundingContext.contains("Before the important passage"), "PDF payload context should stay near the raw PDF artifact.")
        try check(!payload.surroundingContext.contains("Opening page material"), "PDF payload context should not fall back to the document prefix.")

        let emptyPayload = PDFSelectionPayloadBuilder().payload(rawSelection: "  \n", documentText: documentText)
        try check(emptyPayload.selectedText.isEmpty, "Empty PDF selection should stay empty.")
        try check(emptyPayload.surroundingContext.isEmpty, "Empty PDF selection should not fill context with the document prefix.")
    }

    private static func pdfSelectionPayloadUsesLocalPageContextBeforeFullBook() throws {
        let documentText = """
        Early chapter intro: "I mean it." The train left before noon.

        Middle filler chapter without the phrase.

        Late harbor dialogue: "IT mean it." The fog rolled across the pier.
        """
        let localPageWindow = """
        Late harbor dialogue: "IT mean it." The fog rolled across the pier.
        """

        let localPayload = PDFSelectionPayloadBuilder().payload(
            rawSelection: #""IT mean it.""#,
            localContextText: localPageWindow,
            documentText: documentText,
            contextRadius: 120
        )
        try check(localPayload.selectedText == #""I mean it.""#, "Local PDF selection cleaner should repair IT mean.")
        try check(localPayload.surroundingContext.contains("Late harbor dialogue"), "PDF payload should prefer local page context.")
        try check(!localPayload.surroundingContext.contains("Early chapter intro"), "PDF payload must not pull context from earlier pages when local page context matches.")
        try check(localPayload.surroundingContext.contains(#""I mean it.""#), "Cleaned selection should appear in cleaned local context.")

        let fallbackPayload = PDFSelectionPayloadBuilder().payload(
            rawSelection: #""I mean it.""#,
            localContextText: "Unrelated nearby page text without the quote.",
            documentText: documentText,
            contextRadius: 120
        )
        try check(fallbackPayload.surroundingContext.contains("Early chapter intro"), "PDF payload should fall back to documentText when localContextText does not match.")
    }

    private static func selectionSizeGuardAllowsReasonableSelections() throws {
        let guardrail = SelectionSizeGuard(maximumCharacterCount: 120, maximumWordCount: 20)

        let shortResult = guardrail.result(for: "It wasn't his fault.")
        try check(!shortResult.isTooLarge, "Selection size guard should allow short selections.")
        try check(shortResult.characterCount == 20, "Selection size guard character count changed unexpectedly.")
        try check(shortResult.wordCount == 4, "Selection size guard word count changed unexpectedly.")

        let exactCharacterLimit = guardrail.result(for: String(repeating: "a", count: 120))
        try check(!exactCharacterLimit.isTooLarge, "Selection size guard should allow exact character limit.")

        let exactWordLimit = guardrail.result(for: Array(repeating: "word", count: 20).joined(separator: " "))
        try check(!exactWordLimit.isTooLarge, "Selection size guard should allow exact word limit.")
    }

    private static func selectionSizeGuardRejectsAccidentalSelectAll() throws {
        let guardrail = SelectionSizeGuard(maximumCharacterCount: 120, maximumWordCount: 20)

        let longCharacterResult = guardrail.result(for: String(repeating: "a", count: 121))
        try check(longCharacterResult.isTooLarge, "Selection size guard should reject selections over the character limit.")

        let longWordResult = guardrail.result(for: Array(repeating: "word", count: 21).joined(separator: " "))
        try check(longWordResult.isTooLarge, "Selection size guard should reject selections over the word limit.")

        let approximateRangeResult = guardrail.result(characterCount: 121)
        try check(approximateRangeResult.isTooLarge, "Selection size guard should reject oversized selection ranges before substring work.")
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
            "deepseek",
            "gemini",
            "anthropic",
            "kimi-moonshot",
            "qwen-dashscope",
            "glm-zhipu",
            "minimax",
            "openrouter",
            "siliconflow",
            "openai-compatible-custom"
        ], "Provider presets changed order or identity unexpectedly.")

        try check(AIProviderPreset.openAI.configuration == .defaultOpenAI, "OpenAI preset should use the default OpenAI configuration.")
        try check(AIProviderPreset.custom.requiresManualConnectionDetails, "Custom preset should reveal manual connection fields.")
        try check(AIProviderPreset.custom.configuration.baseURL.isEmpty, "Custom preset should not invent a Base URL.")
        try check(AIProviderPreset.custom.configuration.model.isEmpty, "Custom preset should not invent a model.")
        try check(AIProviderPreset.deepSeek.configuration.endpointKind == .chatCompletions, "DeepSeek should default to Chat Completions.")
        try check(AIProviderPreset.deepSeek.configuration.baseURL == "https://api.deepseek.com", "DeepSeek Base URL changed unexpectedly.")
        try check(AIProviderPreset.deepSeek.configuration.model == "deepseek-flash", "DeepSeek default model should be deepseek-flash.")
        try check(AIProviderPreset.gemini.configuration.baseURL == "https://generativelanguage.googleapis.com/v1beta/openai", "Gemini Base URL changed unexpectedly.")
        try check(AIProviderPreset.anthropic.configuration.endpointKind == .anthropicMessages, "Anthropic should use Anthropic Messages.")
        try check(AIProviderPreset.anthropic.configuration.baseURL == "https://api.anthropic.com/v1", "Anthropic Base URL changed unexpectedly.")
        try check(AIProviderPreset.kimi.configuration.baseURL == "https://api.moonshot.cn/v1", "Kimi Base URL should default to China endpoint.")
        try check(AIProviderPreset.qwen.configuration.baseURL == "https://dashscope.aliyuncs.com/compatible-mode/v1", "Qwen Base URL should default to China endpoint.")
        try check(AIProviderPreset.glmZhipu.configuration.baseURL == "https://open.bigmodel.cn/api/paas/v4", "GLM Base URL changed unexpectedly.")
        try check(AIProviderPreset.minimax.configuration.baseURL == "https://api.minimaxi.com/v1", "MiniMax Base URL should default to China endpoint.")
        try check(AIProviderPreset.openRouter.configuration.baseURL == "https://openrouter.ai/api/v1", "OpenRouter Base URL changed unexpectedly.")
        try check(AIProviderPreset.siliconFlow.configuration.baseURL == "https://api.siliconflow.cn/v1", "SiliconFlow Base URL should default to China endpoint.")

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
        try check(missingKey.title == "缺少 API Key", "Missing key diagnostic title changed: \(missingKey.title)")
        try check(
            missingKey.summary.contains("Kimi / Moonshot") && missingKey.suggestions.contains(where: { $0.contains("Kimi / Moonshot") }),
            "Missing key diagnostic should name the selected provider."
        )
        try check(
            missingKey.suggestions.contains(where: { $0.contains("Test & Activate") }),
            "Missing key diagnostic should guide the user to Test & Activate."
        )

        let rejectedKey = AIProviderDiagnostics.diagnose(
            AIClientError.requestFailed(401, "Incorrect API key or unauthorized account."),
            configuration: kimiConfiguration
        )
        try check(rejectedKey.title == "API Key 无效或无访问权限 (401)", "401 should point to key or account access.")
        try check(
            rejectedKey.suggestions.contains(where: { $0.contains("China") && $0.contains("Global") }),
            "Dual-region 401 diagnostic should suggest switching China/Global region."
        )
        try check(
            rejectedKey.suggestions.contains(where: { $0.contains(kimiConfiguration.model) }),
            "Rejected key diagnostic should mention model access."
        )

        let missingModel = AIProviderDiagnostics.diagnose(
            AIClientError.requestFailed(404, "Model does not exist."),
            configuration: kimiConfiguration
        )
        try check(missingModel.title == "模型名称不受支持或不存在 (404)", "404 should point to model or endpoint.")
        try check(
            missingModel.summary.contains(kimiConfiguration.model),
            "Missing model diagnostic should include the configured model."
        )

        let responsesMismatchConfig = AIProviderConfiguration(
            providerKind: .openAICompatible,
            endpointKind: .responses,
            baseURL: "https://api.moonshot.cn/v1",
            model: "kimi-k3.1-pro-highspeed"
        )
        let apiTypeMismatch = AIProviderDiagnostics.diagnose(
            AIClientError.requestFailed(400, "Unsupported responses request shape."),
            configuration: responsesMismatchConfig
        )
        try check(apiTypeMismatch.title == "请求参数或协议不匹配 (400)", "400 unsupported request should point to protocol mismatch.")
        try check(
            apiTypeMismatch.suggestions.contains(where: { $0.contains("Chat Completions") }),
            "API type diagnostic should suggest Chat Completions when endpointKind == .responses."
        )

        let busyProvider = AIProviderDiagnostics.diagnose(
            AIClientError.requestFailed(429, "Rate limit exceeded."),
            configuration: kimiConfiguration
        )
        try check(busyProvider.title == "服务商限流或暂时繁忙 (429)", "429 should point to provider availability.")
        try check(
            busyProvider.suggestions.contains(where: { $0.contains("框选更短的句子") }),
            "Busy provider diagnostic should suggest reducing request size."
        )

        let networkProblem = AIProviderDiagnostics.diagnose(
            URLError(.cannotFindHost),
            configuration: kimiConfiguration
        )
        try check(networkProblem.title == "网络或接口地址无法连接", "DNS failure should point to network or Base URL.")
        try check(
            networkProblem.suggestions.contains(where: { $0.contains("Base URL") }),
            "Network diagnostic should mention Base URL."
        )

        let customConfiguration = AIProviderPreset.custom.configuration
        let incompleteSetup = AIProviderDiagnostics.diagnose(
            AIClientError.invalidConfiguration("Add a Base URL for the selected AI provider."),
            configuration: customConfiguration
        )
        try check(incompleteSetup.title == "连接参数未填完整", "Invalid configuration should point to setup.")
        try check(
            incompleteSetup.suggestions.contains(where: { $0.contains("Base URL") })
                && incompleteSetup.suggestions.contains(where: { $0.contains("Model") }),
            "Incomplete custom setup should mention both Base URL and Model."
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

    private static func readingStateStorePersistsLastSelectedDocument() throws {
        let defaultsSuiteName = "NativeSpeakerCoreChecks-ReadingState-\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: defaultsSuiteName)!
        defer {
            defaults.removePersistentDomain(forName: defaultsSuiteName)
        }

        let store = ReadingStateStore(defaults: defaults)
        let documentID = UUID()

        store.saveLastSelectedDocumentID(documentID)
        try check(store.loadLastSelectedDocumentID() == documentID, "Last selected document ID did not persist.")

        store.saveLastSelectedDocumentID(nil)
        try check(store.loadLastSelectedDocumentID() == nil, "Last selected document ID was not cleared.")
    }

    private static func readingStateStorePersistsPDFPageIndex() throws {
        let defaultsSuiteName = "NativeSpeakerCoreChecks-ReadingState-\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: defaultsSuiteName)!
        defer {
            defaults.removePersistentDomain(forName: defaultsSuiteName)
        }

        let store = ReadingStateStore(defaults: defaults)
        let firstDocumentID = UUID()
        let secondDocumentID = UUID()

        store.savePDFPageIndex(12, for: firstDocumentID)
        store.savePDFPageIndex(4, for: secondDocumentID)
        store.savePDFPageIndex(-1, for: firstDocumentID)

        try check(store.loadPDFPageIndex(for: firstDocumentID) == 12, "Negative PDF page index should not overwrite saved progress.")
        try check(store.loadPDFPageIndex(for: secondDocumentID) == 4, "PDF page index did not persist separately per document.")
        try check(store.loadPDFPageIndex(for: UUID()) == nil, "Unknown document should not have a PDF page index.")
    }

    private static func providerAPIKeyStoreIsolatesKeysByPreset() throws {
        let keychain = InMemoryKeychainStore()
        let store = ProviderAPIKeyStore(secretStore: keychain)

        try store.saveKey("sk-openai-test", forPresetID: "openai")
        let openAIKey = try store.readKey(forPresetID: "openai")
        let deepSeekKey = try store.readKey(forPresetID: "deepseek")
        let kimiKey = try store.readKey(forPresetID: "kimi-moonshot")
        let customKey = try store.readKey(forPresetID: "openai-compatible-custom")
        try check(openAIKey == "sk-openai-test", "OpenAI key was not saved to its own preset slot.")
        try check(deepSeekKey == nil, "DeepSeek should not see OpenAI's saved key.")
        try check(kimiKey == nil, "Kimi should not see OpenAI's saved key.")
        try check(customKey == nil, "Custom should not see OpenAI's saved key.")

        try store.saveKey("sk-kimi-test", forPresetID: "kimi-moonshot")
        let openAIKeyAfterKimi = try store.readKey(forPresetID: "openai")
        let kimiKeyAfterSave = try store.readKey(forPresetID: "kimi-moonshot")
        try check(openAIKeyAfterKimi == "sk-openai-test", "Saving Kimi key overwrote OpenAI key.")
        try check(kimiKeyAfterSave == "sk-kimi-test", "Kimi key was not saved to its own preset slot.")

        try store.deleteKey(forPresetID: "openai")
        let openAIKeyAfterDelete = try store.readKey(forPresetID: "openai")
        let kimiKeyAfterDelete = try store.readKey(forPresetID: "kimi-moonshot")
        try check(openAIKeyAfterDelete == nil, "OpenAI key was not deleted.")
        try check(kimiKeyAfterDelete == "sk-kimi-test", "Deleting OpenAI key removed Kimi key.")
    }

    private static func providerAPIKeyStoreMigratesLegacyKeyOnceToActivePreset() throws {
        let keychain = InMemoryKeychainStore()
        try keychain.save("sk-legacy-kimi", account: NativeSpeakerKeychainAccount.openAIAPIKey)
        let store = ProviderAPIKeyStore(secretStore: keychain)

        let didMigrate = try store.migrateLegacyKeyIfNeeded(activePresetID: "kimi-moonshot")
        let migratedKimiKey = try store.readKey(forPresetID: "kimi-moonshot")
        let legacyKeyAfterMigration = try keychain.read(account: NativeSpeakerKeychainAccount.openAIAPIKey)
        let openAIKeyAfterMigration = try store.readKey(forPresetID: "openai")
        let deepSeekKeyAfterMigration = try store.readKey(forPresetID: "deepseek")
        try check(didMigrate, "Legacy key should migrate once to the active preset.")
        try check(migratedKimiKey == "sk-legacy-kimi", "Migrated legacy key was not written to the active preset slot.")
        try check(legacyKeyAfterMigration == nil, "Legacy shared key account should be deleted after successful migration.")
        try check(openAIKeyAfterMigration == nil, "Legacy key migrated to Kimi should not appear under OpenAI.")
        try check(deepSeekKeyAfterMigration == nil, "Legacy key migrated to Kimi should not appear under DeepSeek.")

        let didMigrateAgain = try store.migrateLegacyKeyIfNeeded(activePresetID: "deepseek")
        let deepSeekKeyAfterSecondCall = try store.readKey(forPresetID: "deepseek")
        try check(!didMigrateAgain, "Legacy migration should only run once.")
        try check(deepSeekKeyAfterSecondCall == nil, "Second migration call should not populate DeepSeek.")
    }

    private static func providerAPIKeyStorePreservesLegacyKeyIfMigrationSaveFails() throws {
        let keychain = InMemoryKeychainStore()
        try keychain.save("sk-legacy-keep", account: NativeSpeakerKeychainAccount.openAIAPIKey)
        keychain.failOnSave = true
        let store = ProviderAPIKeyStore(secretStore: keychain)

        var didThrow = false
        do {
            _ = try store.migrateLegacyKeyIfNeeded(activePresetID: "openai")
        } catch {
            didThrow = true
        }

        let legacyKey = try keychain.read(account: NativeSpeakerKeychainAccount.openAIAPIKey)
        try check(didThrow, "Legacy migration should throw when saving to the target slot fails.")
        try check(legacyKey == "sk-legacy-keep", "Legacy key must not be deleted when migration save fails.")
    }

    private static func providerAPIKeyStoreRejectsEmptyOrWhitespaceKey() throws {
        let keychain = InMemoryKeychainStore()
        let store = ProviderAPIKeyStore(secretStore: keychain)

        var rejectedMissingKey = false
        do {
            try store.saveKey("   \n ", forPresetID: "openai")
        } catch AIClientError.missingAPIKey {
            rejectedMissingKey = true
        }

        let openAIKey = try store.readKey(forPresetID: "openai")
        try check(rejectedMissingKey, "Whitespace-only API key should throw AIClientError.missingAPIKey.")
        try check(openAIKey == nil, "Whitespace-only API key should not be saved.")
    }

    private static func readingDocumentCachesTextMetricsAndPreservesCodableFormat() throws {
        let document = ReadingDocument(title: "Metrics", kind: .text, textContent: "One two three.")
        try check(document.textMetrics.wordCount == 3, "Initial textMetrics wordCount was \(document.textMetrics.wordCount), expected 3.")
        try check(document.textMetrics.characterCount == 14, "Initial textMetrics characterCount was \(document.textMetrics.characterCount), expected 14.")

        document.textContent = "One two three four five."
        try check(document.textMetrics.wordCount == 5, "Mutated textMetrics wordCount was \(document.textMetrics.wordCount), expected 5.")

        let data = try JSONEncoder().encode(document)
        let jsonObject = try JSONSerialization.jsonObject(with: data) as? [String: Any]
        let keys = Set(jsonObject?.keys.map { $0 } ?? [])
        let expectedKeys: Set<String> = [
            "id",
            "title",
            "kindRawValue",
            "fileName",
            "textContent",
            "createdAt",
            "updatedAt",
            "readingProgress"
        ]
        try check(keys.isSubset(of: expectedKeys), "Encoded ReadingDocument contained unexpected keys: \(keys.subtracting(expectedKeys)).")
        try check(!keys.contains("cachedTextMetrics"), "Encoded ReadingDocument must not serialize cachedTextMetrics.")

        let decoded = try JSONDecoder().decode(ReadingDocument.self, from: data)
        try check(decoded.id == document.id, "Decoded ReadingDocument id changed.")
        try check(decoded.textContent == document.textContent, "Decoded ReadingDocument textContent changed.")
        try check(decoded.textMetrics.wordCount == 5, "Decoded ReadingDocument textMetrics wordCount was \(decoded.textMetrics.wordCount), expected 5.")
    }

    private static func readingStateStoreKeepsIndependentTextScrollFractions() throws {
        let defaultsSuiteName = "NativeSpeakerCoreChecks-TextScroll-\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: defaultsSuiteName)!
        defer {
            defaults.removePersistentDomain(forName: defaultsSuiteName)
        }

        let store = ReadingStateStore(defaults: defaults)
        let firstDocumentID = UUID()
        let secondDocumentID = UUID()

        store.saveTextScrollFraction(0.42, for: firstDocumentID)
        store.saveTextScrollFraction(1.4, for: secondDocumentID)

        let firstLoaded = store.loadTextScrollFraction(for: firstDocumentID)
        let secondLoaded = store.loadTextScrollFraction(for: secondDocumentID)
        try check(firstLoaded == 0.42, "First document text scroll fraction did not persist.")
        try check(secondLoaded == 1.0, "Text scroll fraction should clamp upper bound to 1.0.")

        store.saveTextScrollFraction(-0.25, for: firstDocumentID)
        try check(store.loadTextScrollFraction(for: firstDocumentID) == 0.0, "Text scroll fraction should clamp lower bound to 0.0.")
        try check(store.loadTextScrollFraction(for: secondDocumentID) == 1.0, "Updating first document scroll fraction altered second document.")
        try check(store.loadTextScrollFraction(for: UUID()) == nil, "Unknown document should not have a text scroll fraction.")
    }

    private static func readingStateStorePersistsSidebarExpansionState() throws {
        let defaultsSuiteName = "NativeSpeakerCoreChecks-SidebarExpansion-\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: defaultsSuiteName)!
        defer {
            defaults.removePersistentDomain(forName: defaultsSuiteName)
        }

        let store = ReadingStateStore(defaults: defaults)
        try check(store.loadExpandedSidebarDocumentIDs().isEmpty, "Expanded sidebar document IDs should default to empty.")
        try check(!store.loadRemovedSourcesExpanded(), "Removed Sources should default to collapsed.")

        let docA = UUID()
        let docB = UUID()
        store.saveExpandedSidebarDocumentIDs([docA, docB])
        store.saveRemovedSourcesExpanded(true)

        let reloaded = ReadingStateStore(defaults: defaults)
        try check(reloaded.loadExpandedSidebarDocumentIDs() == [docA, docB], "Expanded sidebar document IDs did not persist.")
        try check(reloaded.loadRemovedSourcesExpanded(), "Removed Sources expanded state did not persist.")

        reloaded.saveExpandedSidebarDocumentIDs([])
        reloaded.saveRemovedSourcesExpanded(false)
        try check(store.loadExpandedSidebarDocumentIDs().isEmpty, "Expanded sidebar document IDs did not clear.")
        try check(!store.loadRemovedSourcesExpanded(), "Removed Sources collapsed state did not persist.")
    }

    private static func semanticVersionComparesReleaseAndPrereleaseVersions() throws {
        guard let v041 = SemanticVersion("0.41.0"),
              let v040 = SemanticVersion("0.40.0"),
              let v041Tag = SemanticVersion("v0.41.0"),
              let v041Beta = SemanticVersion("0.41.0-beta.1"),
              let v100 = SemanticVersion("1.0.0"),
              let v0999 = SemanticVersion("0.99.9") else {
            throw CheckFailure("Valid semantic versions failed to parse.")
        }

        try check(v041 > v040, "0.41.0 should be greater than 0.40.0.")
        try check(v041Tag == v041, "v0.41.0 should equal 0.41.0.")
        try check(v041Beta < v041, "0.41.0-beta.1 should be less than 0.41.0.")
        try check(v100 > v0999, "1.0.0 should be greater than 0.99.9.")
        try check(SemanticVersion("") == nil, "Empty version string should return nil.")
        try check(SemanticVersion("not-a-version") == nil, "Invalid version string should return nil.")
        try check(SemanticVersion("1.2.abc") == nil, "Non-numeric patch should return nil.")
    }

    private static func appUpdateEnvironmentDetectsLocalGitAndStandaloneModes() throws {
        let root = try makeTemporaryRoot()
        defer { try? FileManager.default.removeItem(at: root) }

        let repoRoot = root.appending(path: "repo", directoryHint: .isDirectory)
        let repoGit = repoRoot.appending(path: ".git", directoryHint: .isDirectory)
        let repoScripts = repoRoot.appending(path: "Scripts", directoryHint: .isDirectory)
        let repoPackageScript = repoScripts.appending(path: "package-macos-app.sh")
        let repoApp = repoRoot.appending(path: "dist/MurMur Reader.app", directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: repoGit, withIntermediateDirectories: true)
        try FileManager.default.createDirectory(at: repoScripts, withIntermediateDirectories: true)
        try FileManager.default.createDirectory(at: repoApp, withIntermediateDirectories: true)
        try "#!/usr/bin/env bash\n".write(to: repoPackageScript, atomically: true, encoding: .utf8)

        let detectedLocal = AppUpdateEnvironment.detect(bundleURL: repoApp)
        guard case .localGitRepository(let detectedRoot, let detectedBundle) = detectedLocal else {
            throw CheckFailure("Expected localGitRepository mode for <repo>/dist/MurMur Reader.app.")
        }
        try check(
            detectedRoot.standardizedFileURL.path == repoRoot.standardizedFileURL.path,
            "Detected repoRoot mismatch."
        )
        try check(
            detectedBundle.standardizedFileURL.path == repoApp.standardizedFileURL.path,
            "Detected appBundleURL mismatch."
        )

        let standaloneApp = root.appending(path: "Applications/MurMur Reader.app", directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: standaloneApp, withIntermediateDirectories: true)
        let detectedStandalone = AppUpdateEnvironment.detect(bundleURL: standaloneApp)
        try check(detectedStandalone == .standaloneRelease, "Standalone app without .git should resolve to .standaloneRelease.")
    }

    private static func localGitUpdaterChecksBehindCountAndDirtyState() async throws {
        let root = try makeTemporaryRoot()
        defer { try? FileManager.default.removeItem(at: root) }

        let repoRoot = root.appending(path: "repo", directoryHint: .isDirectory)
        let appBundleURL = repoRoot.appending(path: "dist/MurMur Reader.app", directoryHint: .isDirectory)

        let runner = StubCommandRunner { executable, arguments, _ in
            if executable.hasSuffix("git"), arguments.contains("status") {
                return CommandExecutionOutput(exitCode: 0, stdout: " M Sources/Foo.swift\n")
            }
            if executable.hasSuffix("git"), arguments.contains("fetch") {
                return CommandExecutionOutput(exitCode: 0, stdout: "")
            }
            if executable.hasSuffix("git"), arguments.contains("rev-list") {
                return CommandExecutionOutput(exitCode: 0, stdout: "0\t3\n")
            }
            if executable.hasSuffix("git"), arguments.contains("log") {
                return CommandExecutionOutput(
                    exitCode: 0,
                    stdout: "Add sidebar groups\nImprove PDF page context\nAdd local updater\n"
                )
            }
            if executable.hasSuffix("git"), arguments.contains("show") {
                return CommandExecutionOutput(exitCode: 0, stdout: "VERSION=\"0.42.0\"\nBUILD_NUMBER=\"42\"\n")
            }
            return CommandExecutionOutput(exitCode: 0, stdout: "")
        }

        let updater = LocalGitUpdater(
            runner: runner,
            gitExecutablePath: "/usr/bin/git",
            swiftExecutablePath: "/usr/bin/swift"
        )
        let result = try await updater.checkForUpdate(
            repoRoot: repoRoot,
            appBundleURL: appBundleURL,
            currentVersion: "0.41.0"
        )

        try check(result.hasUpdate, "Expected hasUpdate == true when behind by 3 commits.")
        try check(result.behindCommitCount == 3, "Expected behindCommitCount == 3, got \(result.behindCommitCount).")
        try check(result.isWorkingTreeDirty, "Expected isWorkingTreeDirty == true when status returns modified file.")
        try check(result.latestVersion == "0.42.0", "Expected latestVersion == 0.42.0, got \(result.latestVersion ?? "nil").")
        try check(result.changeSummaries.count == 3, "Expected 3 change summaries, got \(result.changeSummaries.count).")
    }

    private static func localGitUpdaterBlocksApplyWhenWorkingTreeIsDirty() async throws {
        let root = try makeTemporaryRoot()
        defer { try? FileManager.default.removeItem(at: root) }

        let repoRoot = root.appending(path: "repo", directoryHint: .isDirectory)
        let appBundleURL = repoRoot.appending(path: "dist/MurMur Reader.app", directoryHint: .isDirectory)

        let runner = StubCommandRunner { executable, arguments, _ in
            if executable.hasSuffix("git"), arguments.contains("status") {
                return CommandExecutionOutput(exitCode: 0, stdout: " M README.md\n")
            }
            return CommandExecutionOutput(exitCode: 0, stdout: "")
        }

        let updater = LocalGitUpdater(
            runner: runner,
            gitExecutablePath: "/usr/bin/git",
            swiftExecutablePath: "/usr/bin/swift"
        )

        var threwDirtyError = false
        do {
            _ = try await updater.applyUpdate(repoRoot: repoRoot, appBundleURL: appBundleURL)
        } catch AppUpdateError.dirtyWorkingTree {
            threwDirtyError = true
        }

        try check(threwDirtyError, "Expected applyUpdate to throw AppUpdateError.dirtyWorkingTree when working tree is dirty.")
        let commands = runner.recordedCommands
        try check(!commands.contains(where: { $0.arguments.contains("pull") }), "Dirty working tree must block git pull.")
        try check(!commands.contains(where: { $0.executable.hasSuffix("swift") }), "Dirty working tree must block swift build.")
        try check(!commands.contains(where: { $0.arguments.contains("Scripts/package-macos-app.sh") }), "Dirty working tree must block packaging.")
    }

    private static func localGitUpdaterBuildsBeforePackagingAndAbortsOnBuildFailure() async throws {
        let root = try makeTemporaryRoot()
        defer { try? FileManager.default.removeItem(at: root) }

        let repoRoot = root.appending(path: "repo", directoryHint: .isDirectory)
        let appBundleURL = repoRoot.appending(path: "dist/MurMur Reader.app", directoryHint: .isDirectory)

        // Case A: swift build fails -> package-macos-app.sh must NEVER run.
        let failingRunner = StubCommandRunner { executable, arguments, _ in
            if executable.hasSuffix("git"), arguments.contains("status") {
                return CommandExecutionOutput(exitCode: 0, stdout: "")
            }
            if executable.hasSuffix("git"), arguments.contains("rev-parse") {
                if arguments.last == "HEAD" {
                    return CommandExecutionOutput(exitCode: 0, stdout: "aaaa1111\n")
                }
                return CommandExecutionOutput(exitCode: 0, stdout: "bbbb2222\n")
            }
            if executable.hasSuffix("swift"), arguments.contains("build") {
                return CommandExecutionOutput(exitCode: 1, stdout: "", stderr: "compile error")
            }
            return CommandExecutionOutput(exitCode: 0, stdout: "")
        }

        let failingUpdater = LocalGitUpdater(
            runner: failingRunner,
            gitExecutablePath: "/usr/bin/git",
            swiftExecutablePath: "/usr/bin/swift"
        )

        var didThrowBuildFailure = false
        do {
            _ = try await failingUpdater.applyUpdate(repoRoot: repoRoot, appBundleURL: appBundleURL)
        } catch AppUpdateError.commandFailed {
            didThrowBuildFailure = true
        }
        try check(didThrowBuildFailure, "Expected applyUpdate to throw when swift build fails.")
        try check(
            !failingRunner.recordedCommands.contains(where: { $0.arguments.contains("Scripts/package-macos-app.sh") }),
            "package-macos-app.sh must NEVER be invoked when swift build fails."
        )

        // Case B: swift build succeeds -> exact step order and readyToRelaunch.
        let passingRunner = StubCommandRunner { executable, arguments, _ in
            if executable.hasSuffix("git"), arguments.contains("status") {
                return CommandExecutionOutput(exitCode: 0, stdout: "")
            }
            if executable.hasSuffix("git"), arguments.contains("rev-parse") {
                if arguments.last == "HEAD" {
                    return CommandExecutionOutput(exitCode: 0, stdout: "aaaa1111\n")
                }
                return CommandExecutionOutput(exitCode: 0, stdout: "bbbb2222\n")
            }
            return CommandExecutionOutput(exitCode: 0, stdout: "")
        }

        let passingUpdater = LocalGitUpdater(
            runner: passingRunner,
            gitExecutablePath: "/usr/bin/git",
            swiftExecutablePath: "/usr/bin/swift"
        )
        let applyResult = try await passingUpdater.applyUpdate(repoRoot: repoRoot, appBundleURL: appBundleURL)
        try check(applyResult == .readyToRelaunch(appBundleURL: appBundleURL), "Expected readyToRelaunch result.")

        let commands = passingRunner.recordedCommands
        let statusIndex = commands.firstIndex(where: { $0.arguments.contains("status") })
        let fetchIndex = commands.firstIndex(where: { $0.arguments.contains("fetch") })
        let revParseIndex = commands.firstIndex(where: { $0.arguments.contains("rev-parse") })
        let pullIndex = commands.firstIndex(where: { $0.arguments.contains("pull") })
        let buildIndex = commands.firstIndex(where: { $0.executable.hasSuffix("swift") && $0.arguments.contains("build") })
        let packageIndex = commands.firstIndex(where: { $0.arguments.contains("Scripts/package-macos-app.sh") })

        guard let statusIndex, let fetchIndex, let revParseIndex, let pullIndex, let buildIndex, let packageIndex else {
            throw CheckFailure("Missing expected update command stage in call sequence.")
        }
        try check(
            statusIndex < fetchIndex &&
            fetchIndex < revParseIndex &&
            revParseIndex < pullIndex &&
            pullIndex < buildIndex &&
            buildIndex < packageIndex,
            "LocalGitUpdater executed update stages out of expected order."
        )
    }

    private static func githubReleaseUpdaterParsesNewerReleaseAndTreats404AsUpToDate() async throws {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [StubURLProtocol.self]
        let session = URLSession(configuration: configuration)
        let apiURL = URL(string: "https://example.invalid/repos/test/releases/latest")!
        let releasesPageURL = URL(string: "https://example.invalid/repos/test/releases")!
        let updater = GitHubReleaseUpdater(session: session, apiURL: apiURL, releasesPageURL: releasesPageURL)

        // 200 newer release
        let newerBody = """
        {
          "tag_name": "v0.42.0",
          "name": "v0.42.0",
          "body": "- Sidebar book grouping\\n- PDF page context\\n- Built-in updater",
          "html_url": "https://example.invalid/repos/test/releases/tag/v0.42.0"
        }
        """.data(using: .utf8)!
        StubURLProtocol.handler = { request in
            let response = HTTPURLResponse(
                url: request.url!,
                statusCode: 200,
                httpVersion: nil,
                headerFields: ["Content-Type": "application/json"]
            )!
            return (response, newerBody)
        }
        let newerResult = try await updater.checkForUpdate(currentVersion: "0.41.0")
        try check(newerResult.hasUpdate, "Expected hasUpdate == true for v0.42.0 over 0.41.0.")
        try check(newerResult.latestVersion == "0.42.0", "Expected latestVersion == 0.42.0.")
        try check(newerResult.changeSummaries.count == 3, "Expected 3 release summary lines.")
        try check(
            newerResult.releasePageURL.absoluteString == "https://example.invalid/repos/test/releases/tag/v0.42.0",
            "Expected releasePageURL to use html_url."
        )

        // 200 same version
        let sameBody = """
        {
          "tag_name": "v0.41.0",
          "name": "v0.41.0",
          "body": "- Current release",
          "html_url": "https://example.invalid/repos/test/releases/tag/v0.41.0"
        }
        """.data(using: .utf8)!
        StubURLProtocol.handler = { request in
            let response = HTTPURLResponse(
                url: request.url!,
                statusCode: 200,
                httpVersion: nil,
                headerFields: ["Content-Type": "application/json"]
            )!
            return (response, sameBody)
        }
        let sameResult = try await updater.checkForUpdate(currentVersion: "0.41.0")
        try check(!sameResult.hasUpdate, "Expected hasUpdate == false for same version v0.41.0.")

        // 404 (no releases published yet) -> up to date without throwing
        StubURLProtocol.handler = { request in
            let response = HTTPURLResponse(
                url: request.url!,
                statusCode: 404,
                httpVersion: nil,
                headerFields: ["Content-Type": "application/json"]
            )!
            return (response, Data("{}".utf8))
        }
        let notFoundResult = try await updater.checkForUpdate(currentVersion: "0.41.0")
        try check(!notFoundResult.hasUpdate, "HTTP 404 should return hasUpdate == false without throwing.")
        try check(notFoundResult.latestVersion == nil, "HTTP 404 should leave latestVersion nil.")
        try check(notFoundResult.releasePageURL == releasesPageURL, "HTTP 404 should fall back to releasesPageURL.")
    }

    private static func updatePreferencesStoreEnforces24HourCooldown() throws {
        let defaultsSuiteName = "NativeSpeakerCoreChecks-UpdatePrefs-\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: defaultsSuiteName)!
        defer {
            defaults.removePersistentDomain(forName: defaultsSuiteName)
        }

        let store = UpdatePreferencesStore(defaults: defaults)
        try check(store.automaticallyChecksForUpdates, "automaticallyChecksForUpdates should default to true.")

        let t0 = Date(timeIntervalSince1970: 1_700_000_000)
        try check(store.shouldRunAutomaticCheck(now: t0), "First automatic update check should be allowed.")

        store.recordAutomaticCheck(at: t0)
        try check(!store.shouldRunAutomaticCheck(now: t0.addingTimeInterval(60)), "Automatic update check should respect 24h cooldown.")
        try check(store.shouldRunAutomaticCheck(now: t0.addingTimeInterval(86_401)), "Automatic update check should run again after 24h.")

        store.automaticallyChecksForUpdates = false
        try check(!store.shouldRunAutomaticCheck(now: t0.addingTimeInterval(200_000)), "Disabled automatic update check should always return false.")
    }

    private static func sourceAnchorCodableRoundTrip() throws {
        let range = TextSourceRange(location: 7, length: 10)
        let anchor = SourceAnchor.textRange(range, selectedText: "Small talk")

        let data = try JSONEncoder().encode(anchor)
        let decoded = try JSONDecoder().decode(SourceAnchor.self, from: data)

        try check(decoded == anchor, "SourceAnchor failed Codable round trip.")
        try check(decoded.kind == .textRange, "Text source anchor kind changed.")
        try check(decoded.textRange == range, "Text source range changed.")
        try check(decoded.selectedTextFingerprint == SourceAnchor.fingerprint(for: "Small talk"), "Text fingerprint changed.")
    }

    private static func sourceAnchorRejectsInvalidTextRanges() throws {
        let documentText = "A short phrase for testing anchors."
        let selectedText = "short phrase"
        let location = (documentText as NSString).range(of: selectedText).location
        let length = (selectedText as NSString).length
        let validAnchor = SourceAnchor.textRange(
            TextSourceRange(location: location, length: length),
            selectedText: selectedText
        )

        try check(
            SourceAnchorValidator.validatedTextRange(
                anchor: validAnchor,
                selectedText: selectedText,
                documentText: documentText
            ) == TextSourceRange(location: location, length: length),
            "Valid text source anchor was rejected."
        )

        let outOfBounds = SourceAnchor.textRange(
            TextSourceRange(location: 200, length: 4),
            selectedText: selectedText
        )
        try check(
            SourceAnchorValidator.validatedTextRange(
                anchor: outOfBounds,
                selectedText: selectedText,
                documentText: documentText
            ) == nil,
            "Out-of-bounds source anchor should be rejected."
        )

        let mismatchedText = SourceAnchor.textRange(
            TextSourceRange(location: 0, length: 1),
            selectedText: selectedText
        )
        try check(
            SourceAnchorValidator.validatedTextRange(
                anchor: mismatchedText,
                selectedText: selectedText,
                documentText: documentText
            ) == nil,
            "Mismatched source anchor should be rejected."
        )
    }

    private static func pdfSourceAnchorRoundTrip() throws {
        let selectedText = "Hello world"
        let anchor = SourceAnchor.pdfPage(3, selectedText: selectedText)

        try check(anchor.kind == .pdfPageSearch, "PDF anchor kind should be pdfPageSearch.")
        try check(anchor.pdfPage?.pageIndex == 3, "PDF anchor page index should be 3.")
        try check(anchor.selectedTextFingerprint != nil, "PDF anchor should have a fingerprint.")

        let encoded = try JSONEncoder().encode(anchor)
        let decoded = try JSONDecoder().decode(SourceAnchor.self, from: encoded)
        try check(decoded == anchor, "PDF source anchor should survive JSON round trip.")
        try check(decoded.pdfPage?.pageIndex == 3, "Decoded PDF page index should be 3.")
        try check(decoded.kind == .pdfPageSearch, "Decoded kind should be pdfPageSearch.")
    }

    private static func pdfTextExtractorReportsTextLayer() async throws {
        let root = try makeTemporaryRoot()
        defer { try? FileManager.default.removeItem(at: root) }

        let pdfURL = root.appending(path: "text-layer.pdf")
        try makeTextLayerPDF(
            text: "This PDF has an embedded text layer for fast import.",
            url: pdfURL
        )

        let result = try await PDFTextExtractor(ocrService: StubOCRService(text: "Unused OCR text")).extract(from: pdfURL)

        try check(result.method == .textLayer, "Embedded PDF text should report the text layer extraction method.")
        try check(result.text.contains("embedded text layer"), "Embedded PDF text was not extracted.")
        try check(result.method.feedbackSummary == "PDF text layer imported", "Text layer feedback summary changed unexpectedly.")
    }

    private static func pdfTextExtractorReportsOCRFallback() async throws {
        let root = try makeTemporaryRoot()
        defer { try? FileManager.default.removeItem(at: root) }

        let pdfURL = root.appending(path: "image-only.pdf")
        try makeBlankPDF(url: pdfURL)

        let result = try await PDFTextExtractor(ocrService: StubOCRService(text: "Stub OCR fallback text")).extract(from: pdfURL)

        try check(result.method == .ocrFallback, "Image-only PDF should report the OCR fallback extraction method.")
        try check(result.text.contains("Stub OCR fallback text"), "OCR fallback text was not returned.")
        try check(result.method.feedbackSummary == "PDF OCR fallback imported", "OCR fallback feedback summary changed unexpectedly.")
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
    private static func findExistingImportDetectsDuplicatePDF() throws {
        let root = try makeTemporaryRoot()
        defer { try? FileManager.default.removeItem(at: root) }

        let store = FileStore(rootDirectory: root)
        let repository = LocalReadingRepository(fileStore: store)

        let sourceDir = root.appending(path: "source", directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: sourceDir, withIntermediateDirectories: true)
        let pdfSource = sourceDir.appending(path: "Revolutionary Road (Richard Yates) (z-library.sk).pdf")
        let content = String(repeating: "x", count: 500)
        try content.write(to: pdfSource, atomically: true, encoding: .utf8)

        _ = try repository.addImportedDocument(title: "Revolutionary Road", kind: .pdf, text: "Some text", originalURL: pdfSource)
        try check(repository.documents.count == 1, "First import should create document.")

        let fileSize = try FileManager.default.attributesOfItem(atPath: pdfSource.path)[.size] as! Int
        let existing = repository.findExistingImport(originalFileName: pdfSource.lastPathComponent, fileSize: fileSize, kind: .pdf)
        try check(existing != nil, "Should find existing document for duplicate PDF.")
        try check(existing?.title == "Revolutionary Road", "Found document title should match.")

        let noMatch = repository.findExistingImport(originalFileName: "Other Book.pdf", fileSize: fileSize, kind: .pdf)
        try check(noMatch == nil, "Should not match different filename.")

        let noMatchSize = repository.findExistingImport(originalFileName: pdfSource.lastPathComponent, fileSize: fileSize + 1, kind: .pdf)
        try check(noMatchSize == nil, "Should not match different file size.")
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
        let anchor = SourceAnchor.textRange(
            TextSourceRange(location: 0, length: 11),
            selectedText: "No worries."
        )
        let request = LookupRequest(
            selectedText: "No worries.",
            surroundingContext: "A: Sorry I am late. B: No worries.",
            documentKind: .text,
            sourceAnchor: anchor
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
        try check(item.sourceAnchor == anchor, "Recorded lookup did not keep the text source anchor.")

        let reloadedRepository = LocalReadingRepository(fileStore: FileStore(rootDirectory: root))
        try check(reloadedRepository.history.first?.sourceAnchor == anchor, "Reloaded lookup lost the text source anchor.")
    }

    @MainActor
    private static func legacyHistoryWithoutSourceAnchorDecodes() throws {
        let root = try makeTemporaryRoot()
        defer { try? FileManager.default.removeItem(at: root) }

        let documentID = UUID()
        let historyID = UUID()
        let createdAt = Date(timeIntervalSince1970: 1_700_000_000)
        let databaseURL = root.appending(path: "Library.json")
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        let legacyJSON = """
        {
          "documents" : [
            {
              "createdAt" : \(createdAt.timeIntervalSinceReferenceDate),
              "fileName" : null,
              "id" : "\(documentID.uuidString)",
              "kindRawValue" : "text",
              "readingProgress" : 0,
              "textContent" : "No worries.",
              "title" : "Legacy",
              "updatedAt" : \(createdAt.timeIntervalSinceReferenceDate)
            }
          ],
          "history" : [
            {
              "createdAt" : \(createdAt.timeIntervalSinceReferenceDate),
              "documentID" : "\(documentID.uuidString)",
              "documentKindRawValue" : "text",
              "explanationSummary" : "表示不用担心。",
              "grammarNotes" : "固定口语表达。",
              "id" : "\(historyID.uuidString)",
              "isFavorite" : false,
              "keyPhrases" : "No worries",
              "naturalExpressionNotes" : "自然、轻松。",
              "selectedText" : "No worries.",
              "surroundingContext" : "A: Sorry I am late. B: No worries.",
              "usageScenarios" : "回应道歉"
            }
          ]
        }
        """
        try legacyJSON.write(to: databaseURL, atomically: true, encoding: .utf8)

        let repository = LocalReadingRepository(fileStore: FileStore(rootDirectory: root))

        try check(repository.history.count == 1, "Legacy history item was not decoded.")
        try check(repository.history.first?.sourceAnchor == nil, "Legacy history without sourceAnchor should decode as nil.")
    }

    @MainActor
    private static func favoriteTogglePersists() throws {
        let root = try makeTemporaryRoot()
        defer { try? FileManager.default.removeItem(at: root) }

        let store = FileStore(rootDirectory: root)
        let repository = LocalReadingRepository(fileStore: store)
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
        try check(item.isFavorite == false, "New lookup should not start as favorite.")

        try repository.toggleFavorite(item)
        try check(item.isFavorite, "Favorite toggle did not update the in-memory item.")

        let reloadedFavoriteRepository = LocalReadingRepository(fileStore: store)
        guard let reloadedFavorite = reloadedFavoriteRepository.history.first else {
            throw CheckFailure("Favorite history item did not reload.")
        }
        try check(reloadedFavorite.isFavorite, "Favorite state did not persist after reload.")

        try reloadedFavoriteRepository.toggleFavorite(reloadedFavorite)
        try check(!reloadedFavorite.isFavorite, "Favorite removal did not update the in-memory item.")

        let reloadedPlainRepository = LocalReadingRepository(fileStore: store)
        try check(reloadedPlainRepository.history.first?.isFavorite == false, "Favorite removal did not persist after reload.")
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

    private static func bookshelfQueryFiltersByKindAndSearchText() throws {
        let baseDate = Date(timeIntervalSince1970: 1_700_000_000)
        let pdfItem = BookshelfDocumentSummary(
            id: UUID(),
            title: "Design Patterns in Swift",
            kind: .pdf,
            wordCount: 1200,
            createdAt: baseDate,
            lastOpenedAt: baseDate,
            favoriteCount: 2,
            progress: BookshelfProgress(fraction: 0.25, label: "Page 10 / 40"),
            excerpt: "Protocols and value types help keep modules decoupled."
        )
        let imageItem = BookshelfDocumentSummary(
            id: UUID(),
            title: "Coffee Chat Screenshot",
            kind: .image,
            wordCount: 45,
            createdAt: baseDate.addingTimeInterval(60),
            lastOpenedAt: nil,
            favoriteCount: 1,
            progress: BookshelfProgress(fraction: nil, label: "Not started"),
            excerpt: "Let us circle back after lunch to align on the launch."
        )
        let textItem = BookshelfDocumentSummary(
            id: UUID(),
            title: "Morning Essay",
            kind: .text,
            wordCount: 320,
            createdAt: baseDate.addingTimeInterval(120),
            lastOpenedAt: nil,
            favoriteCount: 0,
            progress: BookshelfProgress(fraction: 0.5, label: "50%"),
            excerpt: "Concurrency safety makes refactoring calm and predictable."
        )
        let items = [pdfItem, imageItem, textItem]

        let all = BookshelfQuery.filterAndSort(items: items, filter: .all, searchText: "", sortOrder: .recentlyAdded)
        try check(all.count == 3, "Filter .all should return all 3 items.")

        let pdfOnly = BookshelfQuery.filterAndSort(items: items, filter: .pdf, searchText: "", sortOrder: .recentlyAdded)
        try check(pdfOnly.map(\.id) == [pdfItem.id], "Filter .pdf should return only the PDF item.")

        let imageOnly = BookshelfQuery.filterAndSort(items: items, filter: .image, searchText: "", sortOrder: .recentlyAdded)
        try check(imageOnly.map(\.id) == [imageItem.id], "Filter .image should return only the Screenshot item.")

        let textOnly = BookshelfQuery.filterAndSort(items: items, filter: .text, searchText: "", sortOrder: .recentlyAdded)
        try check(textOnly.map(\.id) == [textItem.id], "Filter .text should return only the Text item.")

        let titleSearch = BookshelfQuery.filterAndSort(items: items, filter: .all, searchText: "  coffee  ", sortOrder: .recentlyAdded)
        try check(titleSearch.map(\.id) == [imageItem.id], "Search should match title case-insensitively with whitespace trimmed.")

        let excerptSearch = BookshelfQuery.filterAndSort(items: items, filter: .all, searchText: "CONCURRENCY", sortOrder: .recentlyAdded)
        try check(excerptSearch.map(\.id) == [textItem.id], "Search should match excerpt case-insensitively.")

        let combinedFilter = BookshelfQuery.filterAndSort(items: items, filter: .pdf, searchText: "concurrency", sortOrder: .recentlyAdded)
        try check(combinedFilter.isEmpty, "Combined filter and search should exclude non-matching kind.")
    }

    private static func bookshelfQuerySortsByRecentlyReadAddedFavoritesAndTitle() throws {
        let t0 = Date(timeIntervalSince1970: 1_700_000_000)
        let alpha = BookshelfDocumentSummary(
            id: UUID(),
            title: "Alpha Notes",
            kind: .text,
            wordCount: 100,
            createdAt: t0,
            lastOpenedAt: t0.addingTimeInterval(500),
            favoriteCount: 2,
            progress: BookshelfProgress(fraction: nil, label: "Not started"),
            excerpt: "Alpha"
        )
        let beta = BookshelfDocumentSummary(
            id: UUID(),
            title: "Beta Guide",
            kind: .pdf,
            wordCount: 200,
            createdAt: t0.addingTimeInterval(300),
            lastOpenedAt: nil,
            favoriteCount: 2,
            progress: BookshelfProgress(fraction: nil, label: "Not started"),
            excerpt: "Beta"
        )
        let gamma = BookshelfDocumentSummary(
            id: UUID(),
            title: "Gamma Clip",
            kind: .image,
            wordCount: 50,
            createdAt: t0.addingTimeInterval(100),
            lastOpenedAt: t0.addingTimeInterval(400),
            favoriteCount: 5,
            progress: BookshelfProgress(fraction: nil, label: "Not started"),
            excerpt: "Gamma"
        )
        let delta = BookshelfDocumentSummary(
            id: UUID(),
            title: "alpha Draft",
            kind: .text,
            wordCount: 80,
            createdAt: t0.addingTimeInterval(450),
            lastOpenedAt: nil,
            favoriteCount: 0,
            progress: BookshelfProgress(fraction: nil, label: "Not started"),
            excerpt: "Delta"
        )
        let items = [beta, delta, alpha, gamma]

        let recentlyRead = BookshelfQuery.filterAndSort(items: items, filter: .all, searchText: "", sortOrder: .recentlyRead)
        try check(
            recentlyRead.map(\.id) == [alpha.id, delta.id, gamma.id, beta.id],
            "Recently Read should sort by (lastOpenedAt ?? createdAt) descending."
        )

        let recentlyAdded = BookshelfQuery.filterAndSort(items: items, filter: .all, searchText: "", sortOrder: .recentlyAdded)
        try check(
            recentlyAdded.map(\.id) == [delta.id, beta.id, gamma.id, alpha.id],
            "Recently Added should sort by createdAt descending."
        )

        let mostFavorited = BookshelfQuery.filterAndSort(items: items, filter: .all, searchText: "", sortOrder: .mostFavorited)
        try check(
            mostFavorited.map(\.id) == [gamma.id, alpha.id, beta.id, delta.id],
            "Most Favorited should sort by favoriteCount descending then recent activity."
        )

        let byTitle = BookshelfQuery.filterAndSort(items: items, filter: .all, searchText: "", sortOrder: .title)
        try check(
            byTitle.map(\.id) == [delta.id, alpha.id, beta.id, gamma.id],
            "Title sort should order case-insensitively with createdAt desc tie-breaker."
        )
    }

    private static func bookshelfProgressFormatterFormatsPDFAndTextProgress() throws {
        let pdfFirstPage = BookshelfProgressFormatter.format(
            kind: .pdf,
            pdfPageIndex: 0,
            pdfPageCount: 320,
            textScrollFraction: nil
        )
        try check(pdfFirstPage.fraction == nil, "PDF page 0 should have nil fraction.")
        try check(pdfFirstPage.label == "Page 1 / 320", "PDF page 0 label was '\(pdfFirstPage.label)', expected 'Page 1 / 320'.")

        let pdfMidPage = BookshelfProgressFormatter.format(
            kind: .pdf,
            pdfPageIndex: 14,
            pdfPageCount: 320,
            textScrollFraction: nil
        )
        try check(pdfMidPage.fraction == 15.0 / 320.0, "PDF page 14 fraction mismatch.")
        try check(pdfMidPage.label == "Page 15 / 320", "PDF page 14 label was '\(pdfMidPage.label)', expected 'Page 15 / 320'.")

        let pdfCountOnly = BookshelfProgressFormatter.format(
            kind: .pdf,
            pdfPageIndex: nil,
            pdfPageCount: 12,
            textScrollFraction: nil
        )
        try check(pdfCountOnly.fraction == nil, "PDF with nil pageIndex should have nil fraction.")
        try check(pdfCountOnly.label == "12 pages", "PDF count-only label was '\(pdfCountOnly.label)', expected '12 pages'.")

        let textMid = BookshelfProgressFormatter.format(
            kind: .text,
            pdfPageIndex: nil,
            pdfPageCount: nil,
            textScrollFraction: 0.424
        )
        try check(textMid.fraction == 0.424, "Text scroll 0.424 fraction mismatch.")
        try check(textMid.label == "42%", "Text scroll 0.424 label was '\(textMid.label)', expected '42%'.")

        let textZero = BookshelfProgressFormatter.format(
            kind: .text,
            pdfPageIndex: nil,
            pdfPageCount: nil,
            textScrollFraction: 0.0
        )
        try check(textZero.fraction == nil, "Text scroll 0.0 should have nil fraction.")
        try check(textZero.label == "Not started", "Text scroll 0.0 label was '\(textZero.label)', expected 'Not started'.")
    }

    private static func readingStateStorePersistsBookshelfMetadataAndPreferences() throws {
        let defaultsSuiteName = "NativeSpeakerCoreChecks-Bookshelf-\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: defaultsSuiteName)!
        defer {
            defaults.removePersistentDomain(forName: defaultsSuiteName)
        }

        let store = ReadingStateStore(defaults: defaults)
        let docA = UUID()
        let docB = UUID()
        let openedDate = Date(timeIntervalSince1970: 1_700_123_456)

        try check(store.loadBookshelfDisplayStyle() == .grid, "Bookshelf display style should default to .grid.")
        try check(store.loadBookshelfSortOrder() == .recentlyRead, "Bookshelf sort order should default to .recentlyRead.")

        store.saveBookshelfDisplayStyle(.list)
        store.saveBookshelfSortOrder(.mostFavorited)
        store.saveLastOpenedDate(openedDate, for: docA)
        store.savePDFPageCount(240, for: docA)
        store.savePDFPageCount(0, for: docB)
        store.savePDFPageIndex(9, for: docA)
        store.saveTextScrollFraction(0.55, for: docA)

        store.saveLastOpenedDate(openedDate.addingTimeInterval(60), for: docB)
        store.savePDFPageCount(100, for: docB)
        store.savePDFPageIndex(2, for: docB)
        store.saveTextScrollFraction(0.25, for: docB)

        let reloaded = ReadingStateStore(defaults: defaults)
        try check(reloaded.loadBookshelfDisplayStyle() == .list, "Bookshelf display style .list did not persist.")
        try check(reloaded.loadBookshelfSortOrder() == .mostFavorited, "Bookshelf sort order .mostFavorited did not persist.")
        try check(
            abs((reloaded.loadLastOpenedDate(for: docA)?.timeIntervalSince1970 ?? 0) - openedDate.timeIntervalSince1970) < 0.001,
            "Last opened date did not persist."
        )
        try check(reloaded.loadPDFPageCount(for: docA) == 240, "PDF page count did not persist.")
        try check(reloaded.loadPDFPageCount(for: docB) == 100, "Zero PDF page count should have been ignored and 100 kept.")

        reloaded.removeDocumentState(for: docA)
        try check(reloaded.loadLastOpenedDate(for: docA) == nil, "removeDocumentState did not clear lastOpenedDate.")
        try check(reloaded.loadPDFPageCount(for: docA) == nil, "removeDocumentState did not clear pdfPageCount.")
        try check(reloaded.loadPDFPageIndex(for: docA) == nil, "removeDocumentState did not clear pdfPageIndex.")
        try check(reloaded.loadTextScrollFraction(for: docA) == nil, "removeDocumentState did not clear textScrollFraction.")

        try check(reloaded.loadLastOpenedDate(for: docB) != nil, "removeDocumentState touched unrelated document lastOpenedDate.")
        try check(reloaded.loadPDFPageCount(for: docB) == 100, "removeDocumentState touched unrelated document pdfPageCount.")
        try check(reloaded.loadPDFPageIndex(for: docB) == 2, "removeDocumentState touched unrelated document pdfPageIndex.")
        try check(reloaded.loadTextScrollFraction(for: docB) == 0.25, "removeDocumentState touched unrelated document textScrollFraction.")
    }

    @MainActor
    private static func repositoryRenamesDocumentAndRejectsEmptyTitle() throws {
        let root = try makeTemporaryRoot()
        defer { try? FileManager.default.removeItem(at: root) }

        let store = FileStore(rootDirectory: root)
        let repository = LocalReadingRepository(fileStore: store)
        let document = try repository.addTextDocument(title: "Initial Title", text: "Hello bookshelf.")

        try repository.renameDocument(document, title: "   Polished Title  \n")
        try check(repository.documents.first?.title == "Polished Title", "Document title should be trimmed on rename.")

        let reloaded = LocalReadingRepository(fileStore: store)
        try check(reloaded.documents.first?.title == "Polished Title", "Renamed document title did not persist.")

        var threwEmptyTitle = false
        do {
            try reloaded.renameDocument(document, title: "   \n\t ")
        } catch ReadingRepositoryError.emptyDocumentTitle {
            threwEmptyTitle = true
        }
        try check(threwEmptyTitle, "Whitespace-only title must throw ReadingRepositoryError.emptyDocumentTitle.")
        try check(reloaded.documents.first?.title == "Polished Title", "Rejected rename must not mutate existing title.")
    }

    @MainActor
    private static func deletingDocumentRemovesCachedThumbnail() throws {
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
        let thumbnailURL = try store.thumbnailURL(for: document.id)
        try Data([0x89, 0x50, 0x4E, 0x47]).write(to: thumbnailURL, options: [.atomic])

        try check(FileManager.default.fileExists(atPath: importedURL.path), "Imported file was not copied.")
        try check(FileManager.default.fileExists(atPath: thumbnailURL.path), "Dummy thumbnail PNG was not written.")

        try repository.deleteDocument(document)

        try check(repository.documents.isEmpty, "Document was not deleted.")
        try check(!FileManager.default.fileExists(atPath: importedURL.path), "Imported file was not removed on delete.")
        try check(!FileManager.default.fileExists(atPath: thumbnailURL.path), "Cached thumbnail PNG was not removed on delete.")
    }

    private static func readerPreferencesPersistsAndClampsFontSize() throws {
        let defaultsSuiteName = "NativeSpeakerCoreChecks-ReaderPrefs-\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: defaultsSuiteName)!
        defer {
            defaults.removePersistentDomain(forName: defaultsSuiteName)
        }

        let store = ReadingStateStore(defaults: defaults)
        let defaultsLoaded = store.loadReaderPreferences()
        try check(defaultsLoaded == .default, "Initial reader preferences should match .default.")
        try check(defaultsLoaded.fontFamily == .sans, "Default fontFamily should be .sans.")
        try check(defaultsLoaded.fontSize == 16, "Default fontSize should be 16.")
        try check(defaultsLoaded.lineSpacing == .comfortable, "Default lineSpacing should be .comfortable.")
        try check(defaultsLoaded.contentWidth == .comfortable, "Default contentWidth should be .comfortable.")
        try check(defaultsLoaded.paperTone == .system, "Default paperTone should be .system.")
        try check(defaultsLoaded.speechAccent == .us, "Default speechAccent should be .us.")
        try check(defaultsLoaded.speechRate == .normal, "Default speechRate should be .normal.")

        let custom = ReaderPreferences(
            fontFamily: .serif,
            fontSize: 19,
            lineSpacing: .relaxed,
            contentWidth: .wide,
            paperTone: .warmPaper,
            speechAccent: .uk,
            speechRate: .brisk
        )
        store.saveReaderPreferences(custom)

        let reloaded = ReadingStateStore(defaults: defaults).loadReaderPreferences()
        try check(reloaded == custom, "Custom reader preferences did not round-trip.")

        try check(ReaderPreferences.clampFontSize(10.0) == 14.0, "Font size below minimum should clamp to 14.0.")
        try check(ReaderPreferences.clampFontSize(30.0) == 22.0, "Font size above maximum should clamp to 22.0.")

        var outOfRange = custom
        outOfRange.fontSize = 10.0
        store.saveReaderPreferences(outOfRange)
        try check(ReadingStateStore(defaults: defaults).loadReaderPreferences().fontSize == 14.0, "Saved font size 10.0 should clamp to 14.0.")

        outOfRange.fontSize = 30.0
        store.saveReaderPreferences(outOfRange)
        try check(ReadingStateStore(defaults: defaults).loadReaderPreferences().fontSize == 22.0, "Saved font size 30.0 should clamp to 22.0.")

        var speechOnlyCustom = ReaderPreferences.default
        speechOnlyCustom.speechAccent = .uk
        speechOnlyCustom.speechRate = .brisk
        try check(!speechOnlyCustom.hasCustomTypography, "Changing speech accent/rate alone must not mark typography as customized.")

        var mixedCustom = custom
        try check(mixedCustom.hasCustomTypography, "Custom typography settings should report hasCustomTypography == true.")
        mixedCustom.resetTypographyDefaults()
        try check(!mixedCustom.hasCustomTypography, "resetTypographyDefaults should restore default typography.")
        try check(mixedCustom.fontFamily == .sans && mixedCustom.fontSize == 16 && mixedCustom.paperTone == .system, "Typography fields should reset to defaults.")
        try check(mixedCustom.speechAccent == .uk && mixedCustom.speechRate == .brisk, "resetTypographyDefaults must preserve speech accent and rate.")
    }

    private static func historyQueryFiltersByScopeDocumentAndSearchText() throws {
        let docA = UUID()
        let docB = UUID()

        let itemA1 = LookupHistoryItem(
            documentID: docA,
            request: LookupRequest(
                selectedText: "take it with a grain of salt",
                surroundingContext: "Context A1",
                documentKind: .text
            ),
            result: ExplanationResult(
                chineseExplanation: "半信半疑地听取某事。",
                grammarAnalysis: "固定习语结构。",
                usageScenarios: ["新闻阅读"],
                keyPhrases: ["grain of salt", "be skeptical"],
                naturalExpressionNotes: "不要字面翻译。"
            ),
            isFavorite: true
        )

        let itemA2 = LookupHistoryItem(
            documentID: docA,
            request: LookupRequest(
                selectedText: "call it a day",
                surroundingContext: "Context A2",
                documentKind: .text
            ),
            result: ExplanationResult(
                chineseExplanation: "今天就到这里，收工。",
                grammarAnalysis: "动词短语。",
                usageScenarios: ["下班前"],
                keyPhrases: ["wrap up"],
                naturalExpressionNotes: "口语常用。"
            ),
            isFavorite: false
        )

        let itemB1 = LookupHistoryItem(
            documentID: docB,
            request: LookupRequest(
                selectedText: "cut corners",
                surroundingContext: "Context B1",
                documentKind: .pdf
            ),
            result: ExplanationResult(
                chineseExplanation: "为了省事而偷工减料。",
                grammarAnalysis: "惯用短语。",
                usageScenarios: ["职场讨论"],
                keyPhrases: ["take shortcuts"],
                naturalExpressionNotes: "通常带贬义。"
            ),
            isFavorite: true
        )

        let allItems = [itemA1, itemA2, itemB1]

        try check(HistoryQuery.filter(allItems, scope: .all).count == 3, "Scope .all should return all 3 items.")
        try check(HistoryQuery.filter(allItems, scope: .favorites).map(\.id) == [itemA1.id, itemB1.id], "Scope .favorites should return only favorites.")
        try check(HistoryQuery.filter(allItems, scope: .all, documentID: docA).map(\.id) == [itemA1.id, itemA2.id], "Document filter should scope to docA.")
        try check(HistoryQuery.filter(allItems, scope: .favorites, documentID: docA).map(\.id) == [itemA1.id], "Combined favorites + docA filter failed.")

        try check(HistoryQuery.filter(allItems, searchQuery: "GRAIN").map(\.id) == [itemA1.id], "Case-insensitive English search failed.")
        try check(HistoryQuery.filter(allItems, searchQuery: "偷工减料").map(\.id) == [itemB1.id], "Chinese summary search failed.")
        try check(HistoryQuery.filter(allItems, searchQuery: "wrap up").map(\.id) == [itemA2.id], "Key phrase search failed.")
        try check(HistoryQuery.filter(allItems, scope: .favorites, searchQuery: "   \n ").map(\.id) == [itemA1.id, itemB1.id], "Whitespace-only query should return all scoped items.")
    }

    private static func historyClipboardFormatterProducesCleanReadableNote() throws {
        let fullResult = ExplanationResult(
            chineseExplanation: "字面是把事情放到一边，这里指暂时搁置。",
            grammarAnalysis: "动词短语 put aside + 宾语。",
            usageScenarios: ["团队讨论", "情绪平复后沟通"],
            keyPhrases: ["put aside", "set aside"],
            naturalExpressionNotes: "常见搭配 put aside differences。"
        )
        let formattedFull = HistoryClipboardFormatter.format(selectedText: "  put it aside  ", result: fullResult)
        try check(formattedFull.contains("> put it aside"), "Formatted note should include trimmed quote.")
        try check(formattedFull.contains("中文精讲\n字面是把事情放到一边，这里指暂时搁置。"), "Formatted note should include 中文精讲 section.")
        try check(formattedFull.contains("语法解析\n动词短语 put aside + 宾语。"), "Formatted note should include 语法解析 section.")
        try check(formattedFull.contains("场景与语气\n- 团队讨论\n- 情绪平复后沟通"), "Formatted note should format usageScenarios as bullets.")
        try check(formattedFull.contains("可复用表达\n- put aside\n- set aside"), "Formatted note should format keyPhrases as bullets.")
        try check(formattedFull.contains("自然表达提示\n常见搭配 put aside differences。"), "Formatted note should include 自然表达提示 section.")

        let sparseItem = LookupHistoryItem(
            documentID: nil,
            request: LookupRequest(selectedText: "fair enough", surroundingContext: "", documentKind: .text),
            result: ExplanationResult(
                chineseExplanation: "有道理，说得过去。",
                grammarAnalysis: "",
                usageScenarios: ["   "],
                keyPhrases: ["fair point"],
                naturalExpressionNotes: ""
            )
        )
        let formattedSparse = HistoryClipboardFormatter.format(item: sparseItem)
        try check(!formattedSparse.contains("语法解析"), "Empty grammarNotes section should be omitted.")
        try check(!formattedSparse.contains("场景与语气"), "Empty usageScenarios section should be omitted.")
        try check(!formattedSparse.contains("自然表达提示"), "Empty naturalExpressionNotes section should be omitted.")
        try check(!formattedSparse.contains("\n\n\n"), "Omitting sections must not leave extra blank gaps.")
        try check(formattedSparse.contains("可复用表达\n- fair point"), "Non-empty keyPhrases section should remain formatted.")
    }

    private static func floatingSelectionPlacementHandlesAboveFlipFallbackAndClamping() throws {
        let containerSize = CGSize(width: 900, height: 700)
        let pillSize = CGSize(width: 220, height: 38)

        let normal = FloatingSelectionPlacement.calculate(
            selectionRect: CGRect(x: 340, y: 300, width: 160, height: 24),
            containerSize: containerSize,
            pillSize: pillSize
        )
        try check(normal.placedAboveSelection, "Mid-screen selection should place pill above.")
        try check(!normal.usedFallback, "Mid-screen selection should not use fallback.")
        try check(abs(normal.center.x - 420) < 0.01, "Mid-screen pill center.x should align with selection midX.")

        let nearTop = FloatingSelectionPlacement.calculate(
            selectionRect: CGRect(x: 340, y: 12, width: 160, height: 22),
            containerSize: containerSize,
            pillSize: pillSize
        )
        try check(!nearTop.placedAboveSelection, "Top-edge selection should flip pill below.")
        try check(!nearTop.usedFallback, "Top-edge selection should not use fallback.")

        let tall = FloatingSelectionPlacement.calculate(
            selectionRect: CGRect(x: 200, y: 10, width: 300, height: 680),
            containerSize: containerSize,
            pillSize: pillSize
        )
        try check(tall.usedFallback, "Full-height selection should use bottom-center fallback.")
        try check(!tall.placedAboveSelection, "Fallback should not claim placedAboveSelection.")

        let nearLeft = FloatingSelectionPlacement.calculate(
            selectionRect: CGRect(x: 8, y: 300, width: 20, height: 20),
            containerSize: containerSize,
            pillSize: pillSize
        )
        try check(nearLeft.center.x >= 12 + 110 - 0.01, "Left-edge selection should clamp pill inside left margin.")

        let nearRight = FloatingSelectionPlacement.calculate(
            selectionRect: CGRect(x: 880, y: 300, width: 16, height: 20),
            containerSize: containerSize,
            pillSize: pillSize
        )
        try check(nearRight.center.x <= 900 - 12 - 110 + 0.01, "Right-edge selection should clamp pill inside right margin.")

        let nilFallback = FloatingSelectionPlacement.calculate(
            selectionRect: nil,
            containerSize: containerSize,
            pillSize: pillSize
        )
        try check(nilFallback.usedFallback, "nil selectionRect should use fallback.")

        let offscreenFallback = FloatingSelectionPlacement.calculate(
            selectionRect: CGRect(x: 300, y: -200, width: 140, height: 20),
            containerSize: containerSize,
            pillSize: pillSize
        )
        try check(offscreenFallback.usedFallback, "Off-screen selectionRect should use fallback.")

        let narrowContainer = FloatingSelectionPlacement.calculate(
            selectionRect: CGRect(x: 10, y: 200, width: 120, height: 24),
            containerSize: CGSize(width: 200, height: 500),
            pillSize: pillSize
        )
        try check(abs(narrowContainer.center.x - 100) < 0.01, "Container narrower than pill + margins should center pill horizontally.")
    }

    @MainActor
    private static func libraryAndHistorySchemasRemainUnchangedAfterR85Preferences() throws {
        let root = try makeTemporaryRoot()
        defer { try? FileManager.default.removeItem(at: root) }

        let defaultsSuiteName = "NativeSpeakerCoreChecks-SchemaR85-\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: defaultsSuiteName)!
        defer {
            defaults.removePersistentDomain(forName: defaultsSuiteName)
        }

        let stateStore = ReadingStateStore(defaults: defaults)
        let customPrefs = ReaderPreferences(
            fontFamily: .serif,
            fontSize: 20,
            lineSpacing: .relaxed,
            contentWidth: .wide,
            paperTone: .warmPaper,
            speechAccent: .uk,
            speechRate: .slow
        )
        stateStore.saveReaderPreferences(customPrefs)

        let fileStore = FileStore(rootDirectory: root)
        let repository = LocalReadingRepository(fileStore: fileStore)
        let sourceURL = root.appending(path: "schema.txt")
        try "Keep Library.json unchanged.".write(to: sourceURL, atomically: true, encoding: .utf8)
        let document = try repository.addImportedDocument(
            title: "Schema Guard",
            kind: .text,
            text: "Keep Library.json unchanged.",
            originalURL: sourceURL
        )
        let request = LookupRequest(
            selectedText: "Keep Library.json unchanged.",
            surroundingContext: "Keep Library.json unchanged.",
            documentKind: .text,
            sourceAnchor: .textRange(TextSourceRange(location: 0, length: 28), selectedText: "Keep Library.json unchanged.")
        )
        let result = ExplanationResult(
            chineseExplanation: "保持数据结构不变。",
            grammarAnalysis: "祈使句。",
            usageScenarios: ["版本兼容"],
            keyPhrases: ["keep unchanged"],
            naturalExpressionNotes: "简洁直接。"
        )
        let item = try repository.recordLookup(document: document, request: request, result: result)

        let databaseURL = root.appending(path: "Library.json")
        let data = try Data(contentsOf: databaseURL)
        let jsonObject = try JSONSerialization.jsonObject(with: data) as? [String: Any]
        let docsArray = jsonObject?["documents"] as? [[String: Any]]
        let historyArray = jsonObject?["history"] as? [[String: Any]]
        try check(docsArray?.count == 1, "Library.json should contain 1 document.")
        try check(historyArray?.count == 1, "Library.json should contain 1 history item.")

        let docKeys = Set(docsArray?.first?.keys.map { $0 } ?? [])
        let expectedDocKeys: Set<String> = [
            "id",
            "title",
            "kindRawValue",
            "fileName",
            "textContent",
            "createdAt",
            "updatedAt",
            "readingProgress"
        ]
        try check(docKeys == expectedDocKeys, "Library.json document keys changed: \(docKeys).")
        try check(!docKeys.contains("readerPreferences") && jsonObject?["readerPreferences"] == nil, "Preferences must live in UserDefaults, not Library.json.")

        let reloadedRepo = LocalReadingRepository(fileStore: fileStore)
        try check(reloadedRepo.documents.first?.id == document.id, "Document did not round-trip.")
        try check(reloadedRepo.history.first?.id == item.id, "History item did not round-trip.")
        try check(ReadingStateStore(defaults: defaults).loadReaderPreferences() == customPrefs, "Preferences did not stay intact in UserDefaults.")
    }

    private static func offlineSpeechTextNormalizerCollapsesElongatedInterjectionsSafely() throws {
        try check(OfflineSpeechTextNormalizer.normalize("Ohhhh, really?") == "Oh, really?", "Should collapse 'Ohhhh' to 'Oh'.")
        try check(OfflineSpeechTextNormalizer.normalize("OHHHH noooo!") == "Oh no!", "Should collapse all-caps 'OHHHH noooo!' to 'Oh no!'.")
        try check(OfflineSpeechTextNormalizer.normalize("ummmm... hmmmm, yessss!") == "um... hmm, yes!", "Should collapse ummmm/hmmmm/yessss.")
        try check(OfflineSpeechTextNormalizer.normalize("soooo good") == "so good", "Should collapse 'soooo' to 'so'.")
        try check(OfflineSpeechTextNormalizer.normalize("pleaaase waitttt") == "please wait", "General fallback should collapse 3+ repeated letters.")
        try check(OfflineSpeechTextNormalizer.normalize("aaahhh uhhhh shhhh wowwww whoooaa") == "ah uh shh wow whoa", "Should normalize common interjections.")

        let untouched = "I see how you feel about Book III on www.example.com."
        try check(OfflineSpeechTextNormalizer.normalize(untouched) == untouched, "Normal double-letter words, Roman numeral III, and www must stay untouched.")
    }

    private static func wavEncoderBuildsValidRIFFHeaderForPCM24kHz() throws {
        let pcmData = Data((0..<480).map { UInt8($0 % 251) })
        let wavData = WAVEncoder.wrapPCM16Mono(pcmData, sampleRate: 24_000)

        try check(wavData.count == 44 + 480, "WAV output length was \(wavData.count), expected \(44 + 480).")
        try check(String(data: wavData.subdata(in: 0..<4), encoding: .ascii) == "RIFF", "Missing RIFF header magic.")
        try check(String(data: wavData.subdata(in: 8..<12), encoding: .ascii) == "WAVE", "Missing WAVE header magic.")
        try check(String(data: wavData.subdata(in: 12..<16), encoding: .ascii) == "fmt ", "Missing fmt chunk magic.")
        try check(String(data: wavData.subdata(in: 36..<40), encoding: .ascii) == "data", "Missing data chunk magic.")

        func readUInt32LE(at offset: Int) -> UInt32 {
            wavData.subdata(in: offset..<(offset + 4)).withUnsafeBytes {
                UInt32(littleEndian: $0.load(as: UInt32.self))
            }
        }
        func readUInt16LE(at offset: Int) -> UInt16 {
            wavData.subdata(in: offset..<(offset + 2)).withUnsafeBytes {
                UInt16(littleEndian: $0.load(as: UInt16.self))
            }
        }

        try check(readUInt32LE(at: 4) == UInt32(36 + 480), "RIFF chunk size mismatch.")
        try check(readUInt32LE(at: 16) == 16, "Subchunk1Size must be 16 for PCM.")
        try check(readUInt16LE(at: 20) == 1, "AudioFormat must be 1 (PCM).")
        try check(readUInt16LE(at: 22) == 1, "NumChannels must be 1 (mono).")
        try check(readUInt32LE(at: 24) == 24_000, "SampleRate must be 24000.")
        try check(readUInt32LE(at: 28) == 48_000, "ByteRate must be 48000.")
        try check(readUInt16LE(at: 32) == 2, "BlockAlign must be 2.")
        try check(readUInt16LE(at: 34) == 16, "BitsPerSample must be 16.")
        try check(readUInt32LE(at: 40) == 480, "Subchunk2Size must be 480.")
        try check(wavData.subdata(in: 44..<wavData.count) == pcmData, "PCM payload bytes changed.")
    }

    private static func speechAudioCacheStoresHitsEvictsLRUAndClears() throws {
        let root = try makeTemporaryRoot()
        defer { try? FileManager.default.removeItem(at: root) }

        let fileStore = FileStore(rootDirectory: root)
        let cache = SpeechAudioCache(fileStore: fileStore, maxBytes: 1200, maxFiles: 3)

        let key1 = SpeechAudioCache.cacheKey(engine: .gemini, style: .conversational, accent: .us, rate: .normal, model: "m", voice: "Aoede", text: "one", emotionHint: nil)
        let key2 = SpeechAudioCache.cacheKey(engine: .gemini, style: .conversational, accent: .us, rate: .normal, model: "m", voice: "Aoede", text: "two", emotionHint: nil)
        let key3 = SpeechAudioCache.cacheKey(engine: .gemini, style: .conversational, accent: .us, rate: .normal, model: "m", voice: "Aoede", text: "three", emotionHint: nil)
        let key4 = SpeechAudioCache.cacheKey(engine: .gemini, style: .conversational, accent: .us, rate: .normal, model: "m", voice: "Aoede", text: "four", emotionHint: nil)

        try check(key1.count == 64 && key1 != key2, "Cache keys should be distinct 64-char SHA-256 hex strings.")

        let clip1 = SynthesizedAudioClip(data: Data(repeating: 0x11, count: 350), fileExtension: "wav", appliesClientPlaybackRate: true)
        let clip2 = SynthesizedAudioClip(data: Data(repeating: 0x22, count: 350), fileExtension: "wav", appliesClientPlaybackRate: true)
        let clip3 = SynthesizedAudioClip(data: Data(repeating: 0x33, count: 350), fileExtension: "wav", appliesClientPlaybackRate: true)
        let clip4 = SynthesizedAudioClip(data: Data(repeating: 0x44, count: 350), fileExtension: "mp3", appliesClientPlaybackRate: true)

        _ = try cache.store(clip1, forKey: key1)
        Thread.sleep(forTimeInterval: 0.015)
        _ = try cache.store(clip2, forKey: key2)
        Thread.sleep(forTimeInterval: 0.015)
        _ = try cache.store(clip3, forKey: key3)
        Thread.sleep(forTimeInterval: 0.015)

        // Touch clip1 so clip2 becomes the least recently used entry.
        let hit1 = cache.cachedClip(forKey: key1)
        try check(hit1?.data == clip1.data && hit1?.fileExtension == "wav", "Expected cache hit on clip1.")
        Thread.sleep(forTimeInterval: 0.015)

        _ = try cache.store(clip4, forKey: key4)

        try check(cache.totalByteSize() <= 1200, "Cache size \(cache.totalByteSize()) exceeded maxBytes 1200.")
        try check(cache.cachedClip(forKey: key2) == nil, "LRU clip2 should have been evicted.")
        try check(cache.cachedClip(forKey: key1)?.data == clip1.data, "Recently accessed clip1 should stay cached.")
        try check(cache.cachedClip(forKey: key3)?.data == clip3.data, "clip3 should stay cached.")
        try check(cache.cachedClip(forKey: key4)?.data == clip4.data, "Newly stored clip4 should stay cached.")
        try check(cache.cachedClip(forKey: key4, appliesClientPlaybackRate: false)?.appliesClientPlaybackRate == false, "cachedClip should preserve explicit appliesClientPlaybackRate flag.")

        try cache.clearAll()
        try check(cache.totalByteSize() == 0, "clearAll() must reset totalByteSize() to 0.")
        try check(cache.cachedClip(forKey: key4) == nil, "clearAll() must remove cached clips.")
    }

    private static func speechAPIKeyStoreIsolatesEnginesAndReusesOpenAIKeySafely() throws {
        let keychain = InMemoryKeychainStore()
        let speechStore = SpeechAPIKeyStore(secretStore: keychain)
        let providerStore = ProviderAPIKeyStore(secretStore: keychain)

        try speechStore.saveDedicatedKey("AIza-gemini-speech", for: .gemini)
        let hasGeminiSpeech = try speechStore.hasDedicatedKey(for: .gemini)
        let grokSpeech = try speechStore.readDedicatedKey(for: .xaiGrok)
        let openAISpeech = try speechStore.readDedicatedKey(for: .openAI)
        let grokEffective = try speechStore.effectiveKey(for: .xaiGrok, providerKeyStore: providerStore)
        try check(hasGeminiSpeech, "Gemini dedicated speech key should be saved.")
        try check(grokSpeech == nil, "Gemini key must not leak to xAI Grok.")
        try check(openAISpeech == nil, "Gemini key must not leak to OpenAI.")
        try check(grokEffective == nil, "xAI Grok should have no effective key.")

        try providerStore.saveKey("sk-openai-shared-text", forPresetID: AIProviderPreset.openAI.id)
        let sharedEffective = try speechStore.effectiveKey(for: .openAI, providerKeyStore: providerStore)
        try check(sharedEffective?.key == "sk-openai-shared-text" && sharedEffective?.usesSharedProviderKey == true, "OpenAI speech should fall back to saved OpenAI text key.")

        try speechStore.saveDedicatedKey("sk-openai-dedicated-speech", for: .openAI)
        let dedicatedEffective = try speechStore.effectiveKey(for: .openAI, providerKeyStore: providerStore)
        try check(dedicatedEffective?.key == "sk-openai-dedicated-speech" && dedicatedEffective?.usesSharedProviderKey == false, "Dedicated OpenAI speech key should override shared text key.")

        try speechStore.deleteDedicatedKey(for: .openAI)
        let hasDedicatedAfterDelete = try speechStore.hasDedicatedKey(for: .openAI)
        try check(!hasDedicatedAfterDelete, "Dedicated OpenAI speech key should be deleted.")
        let fallbackAfterDelete = try speechStore.effectiveKey(for: .openAI, providerKeyStore: providerStore)
        try check(fallbackAfterDelete?.key == "sk-openai-shared-text" && fallbackAfterDelete?.usesSharedProviderKey == true, "Deleting dedicated speech key must fall back to OpenAI text key.")
        let openAITextKeyAfterDelete = try providerStore.readKey(forPresetID: AIProviderPreset.openAI.id)
        try check(openAITextKeyAfterDelete == "sk-openai-shared-text", "deleteDedicatedKey must never delete api-key.openai.")

        var rejectedEmpty = false
        do {
            try speechStore.saveDedicatedKey("  \n ", for: .gemini)
        } catch SpeechSynthesisError.missingAPIKey(.gemini) {
            rejectedEmpty = true
        }
        try check(rejectedEmpty, "Empty speech API key should throw missingAPIKey.")
    }

    private static func onlineSpeechSynthesisClientFormatsRequestsAndRedactsErrors() async throws {
        func readRequestBodyData(_ request: URLRequest) -> Data {
            if let body = request.httpBody {
                return body
            }
            guard let stream = request.httpBodyStream else {
                return Data()
            }
            stream.open()
            defer { stream.close() }
            var data = Data()
            let buffer = UnsafeMutablePointer<UInt8>.allocate(capacity: 4096)
            defer { buffer.deallocate() }
            while stream.hasBytesAvailable {
                let read = stream.read(buffer, maxLength: 4096)
                if read > 0 {
                    data.append(buffer, count: read)
                } else {
                    break
                }
            }
            return data
        }

        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [StubURLProtocol.self]
        let session = URLSession(configuration: configuration)
        let client = OnlineSpeechSynthesisClient(session: session)

        // 1. Gemini TTS request + base64 PCM -> WAV wrapping
        let samplePCM = Data((0..<480).map { UInt8($0 % 200) })
        StubURLProtocol.handler = { request in
            try check(
                request.url?.absoluteString == "https://generativelanguage.googleapis.com/v1beta/models/gemini-3.8-flash-lite-tts:generateContent",
                "Unexpected Gemini endpoint: \(request.url?.absoluteString ?? "nil")"
            )
            try check(request.url?.query == nil, "Gemini API key must never be placed in URL query string.")
            try check(request.value(forHTTPHeaderField: "x-goog-api-key") == "AIza-test-key", "Missing x-goog-api-key header.")

            let bodyData = readRequestBodyData(request)
            let json = try JSONSerialization.jsonObject(with: bodyData) as? [String: Any]
            let genConfig = json?["generationConfig"] as? [String: Any]
            let modalities = genConfig?["responseModalities"] as? [String]
            let speechConfig = genConfig?["speechConfig"] as? [String: Any]
            let voiceConfig = speechConfig?["voiceConfig"] as? [String: Any]
            let prebuilt = voiceConfig?["prebuiltVoiceConfig"] as? [String: Any]
            try check(modalities == ["AUDIO"], "Gemini responseModalities must be [AUDIO].")
            try check(prebuilt?["voiceName"] as? String == "Kore", "Gemini default voice should be Kore.")

            let responsePayload: [String: Any] = [
                "candidates": [
                    [
                        "content": [
                            "parts": [
                                [
                                    "inlineData": [
                                        "mimeType": "audio/L16;codec=pcm;rate=24000",
                                        "data": samplePCM.base64EncodedString()
                                    ]
                                ]
                            ]
                        ]
                    ]
                ]
            ]
            let responseData = try JSONSerialization.data(withJSONObject: responsePayload)
            let response = HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: ["Content-Type": "application/json"])!
            return (response, responseData)
        }

        let geminiClip = try await client.synthesize(
            SpeechSynthesisRequest(text: "Ohhhh, really?", engine: .gemini, style: .conversational, accent: .us, rate: .normal),
            apiKey: "AIza-test-key"
        )
        try check(geminiClip.fileExtension == "wav", "Gemini PCM should wrap as wav.")
        try check(geminiClip.appliesClientPlaybackRate == true, "Gemini clip should apply client playback rate.")
        try check(geminiClip.data.count == 44 + 480, "Wrapped WAV length mismatch.")
        try check(String(data: geminiClip.data.subdata(in: 0..<4), encoding: .ascii) == "RIFF", "Gemini WAV missing RIFF header.")

        // 2. xAI Grok TTS request
        let mp3Stub = Data([0x49, 0x44, 0x33, 0x01, 0x02, 0x03])
        StubURLProtocol.handler = { request in
            try check(request.url?.absoluteString == "https://api.x.ai/v1/tts", "Unexpected xAI endpoint.")
            try check(request.value(forHTTPHeaderField: "Authorization") == "Bearer xai-test-key", "Missing xAI Bearer auth.")
            let bodyData = readRequestBodyData(request)
            let json = try JSONSerialization.jsonObject(with: bodyData) as? [String: Any]
            try check(json?["text"] as? String == "Hello there", "xAI text mismatch.")
            try check(json?["voice_id"] as? String == "ara", "xAI default voice_id should remain ara regardless of style.")
            try check(json?["language"] as? String == "en-GB", "xAI language should be en-GB.")
            let response = HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: ["Content-Type": "audio/mpeg"])!
            return (response, mp3Stub)
        }
        let grokClip = try await client.synthesize(
            SpeechSynthesisRequest(text: "Hello there", engine: .xaiGrok, style: .warmNarrative, accent: .uk, rate: .slow),
            apiKey: "xai-test-key"
        )
        try check(grokClip.fileExtension == "mp3" && grokClip.data == mp3Stub, "xAI should return mp3 clip.")
        try check(grokClip.appliesClientPlaybackRate == true, "xAI clip should apply client playback rate.")

        // 3. OpenAI TTS request
        StubURLProtocol.handler = { request in
            try check(request.url?.absoluteString == "https://api.openai.com/v1/audio/speech", "Unexpected OpenAI TTS endpoint.")
            try check(request.value(forHTTPHeaderField: "Authorization") == "Bearer sk-test-key", "Missing OpenAI Bearer auth.")
            let bodyData = readRequestBodyData(request)
            let json = try JSONSerialization.jsonObject(with: bodyData) as? [String: Any]
            try check(json?["model"] as? String == "gpt-4o-mini-tts", "OpenAI TTS model mismatch.")
            try check(json?["voice"] as? String == "coral", "OpenAI default voice should remain coral regardless of style.")
            try check(json?["instructions"] as? String != nil, "OpenAI gpt-4o-mini-tts should include instructions.")
            let speed = json?["speed"] as? Double ?? 0
            try check(abs(speed - 1.15) < 0.01, "OpenAI brisk speed should be 1.15.")
            let response = HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: ["Content-Type": "audio/mpeg"])!
            return (response, mp3Stub)
        }
        let openAIClip = try await client.synthesize(
            SpeechSynthesisRequest(text: "Good morning", engine: .openAI, style: .crispCoach, accent: .us, rate: .brisk),
            apiKey: "sk-test-key"
        )
        try check(openAIClip.fileExtension == "mp3" && openAIClip.appliesClientPlaybackRate == false, "OpenAI server-side speed should set appliesClientPlaybackRate = false.")

        // 4. Error classification & secret redaction (401, 429, 400)
        StubURLProtocol.handler = { request in
            let response = HTTPURLResponse(url: request.url!, statusCode: 401, httpVersion: nil, headerFields: nil)!
            return (response, Data("{\"error\":{\"message\":\"Bad key AIzaSyLeak123456\"}}".utf8))
        }
        var caughtAuth = false
        do {
            _ = try await client.synthesize(SpeechSynthesisRequest(text: "Test", engine: .gemini), apiKey: "AIza-bad")
        } catch SpeechSynthesisError.authenticationFailed(.gemini) {
            caughtAuth = true
        }
        try check(caughtAuth, "401 should map to authenticationFailed(.gemini).")

        StubURLProtocol.handler = { request in
            let response = HTTPURLResponse(url: request.url!, statusCode: 429, httpVersion: nil, headerFields: nil)!
            return (response, Data("rate limit".utf8))
        }
        var caughtRateLimit = false
        do {
            _ = try await client.synthesize(SpeechSynthesisRequest(text: "Test", engine: .openAI), apiKey: "sk-test")
        } catch SpeechSynthesisError.rateLimited(.openAI) {
            caughtRateLimit = true
        }
        try check(caughtRateLimit, "429 should map to rateLimited(.openAI).")

        StubURLProtocol.handler = { request in
            let response = HTTPURLResponse(url: request.url!, statusCode: 400, httpVersion: nil, headerFields: nil)!
            return (response, Data("{\"error\":{\"message\":\"Rejected AIzaSySecret123456, xai-secret-999999, and sk-secret-abcdef token\"}}".utf8))
        }
        do {
            _ = try await client.synthesize(SpeechSynthesisRequest(text: "Test", engine: .gemini), apiKey: "AIza-test")
            throw CheckFailure("400 should throw requestFailed.")
        } catch let error as SpeechSynthesisError {
            guard case .requestFailed(400, let message) = error else {
                throw CheckFailure("Expected requestFailed(400, _), got \(error).")
            }
            try check(!message.contains("AIzaSySecret") && !message.contains("xai-secret-999999") && !message.contains("sk-secret-abcdef"), "Secret keys leaked in speech error: \(message)")
        }

        // 5. Malformed Gemini 200 OK JSON maps cleanly to invalidAudioResponse
        StubURLProtocol.handler = { request in
            let response = HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: ["Content-Type": "application/json"])!
            return (response, Data("not valid json".utf8))
        }
        var caughtInvalidAudio = false
        do {
            _ = try await client.synthesize(SpeechSynthesisRequest(text: "Test", engine: .gemini), apiKey: "AIza-test")
        } catch SpeechSynthesisError.invalidAudioResponse {
            caughtInvalidAudio = true
        }
        try check(caughtInvalidAudio, "Malformed Gemini JSON response should throw invalidAudioResponse.")
    }

    @MainActor
    private static func followUpPersistsBackwardsCompatiblyAndIntegratesSearchAndClipboard() async throws {
        // 1. Decode legacy LookupHistoryItem JSON without "followUps" key
        let itemID = UUID()
        let legacyJSON = """
        {
          "id": "\(itemID.uuidString)",
          "selectedText": "take it with a grain of salt",
          "surroundingContext": "Context sentence.",
          "documentKindRawValue": "text",
          "explanationSummary": "不要全信。",
          "grammarNotes": "固定习语。",
          "usageScenarios": "新闻阅读",
          "keyPhrases": "grain of salt",
          "naturalExpressionNotes": "口语常用。",
          "isFavorite": false,
          "createdAt": 0
        }
        """.data(using: .utf8)!
        let decodedLegacy = try JSONDecoder().decode(LookupHistoryItem.self, from: legacyJSON)
        try check(decodedLegacy.followUps.isEmpty, "Legacy LookupHistoryItem without followUps key should decode with empty followUps.")

        // 2. Repository persistence + 8-field ReadingDocument guard
        let root = try makeTemporaryRoot()
        defer { try? FileManager.default.removeItem(at: root) }
        let fileStore = FileStore(rootDirectory: root)
        let repository = LocalReadingRepository(fileStore: fileStore)
        let docSourceURL = root.appending(path: "followup-doc.txt")
        let docText = "That meeting was a lot to take in."
        try docText.write(to: docSourceURL, atomically: true, encoding: .utf8)
        let doc = try repository.addImportedDocument(title: "Follow-up Doc", kind: .text, text: docText, originalURL: docSourceURL)
        let lookupReq = LookupRequest(selectedText: "a lot to take in", surroundingContext: doc.textContent, documentKind: .text)
        let lookupRes = ExplanationResult(
            chineseExplanation: "信息量很大，一时消化不了。",
            grammarAnalysis: "名词短语 + 不定式定语。",
            usageScenarios: ["会后交流"],
            keyPhrases: ["a lot to take in"],
            naturalExpressionNotes: "很地道的口语。"
        )
        let savedItem = try repository.recordLookup(document: doc, request: lookupReq, result: lookupRes)

        let turn = ExplanationFollowUp(
            question: "换更口语的说法",
            answer: "更口语一点可以说 That was overwhelming 或 My brain is fried."
        )
        try repository.appendFollowUp(turn, toHistoryItemID: savedItem.id)

        let reloaded = LocalReadingRepository(fileStore: fileStore)
        try check(reloaded.history.first?.followUps.count == 1, "Appended follow-up did not persist across reload.")
        try check(reloaded.history.first?.followUps.first?.answer.contains("overwhelming") == true, "Follow-up answer mismatch after reload.")

        // Verify ReadingDocument still has exact 8 keys in Library.json
        let libraryData = try Data(contentsOf: root.appending(path: "Library.json"))
        let jsonObject = try JSONSerialization.jsonObject(with: libraryData) as? [String: Any]
        let docsArray = jsonObject?["documents"] as? [[String: Any]]
        let docKeys = Set(docsArray?.first?.keys.map { $0 } ?? [])
        let expectedDocKeys: Set<String> = ["id", "title", "kindRawValue", "fileName", "textContent", "createdAt", "updatedAt", "readingProgress"]
        try check(docKeys == expectedDocKeys, "ReadingDocument 8-field schema changed: \(docKeys)")

        // 3. HistoryQuery searches followUps question and answer
        try check(HistoryQuery.filter(reloaded.history, searchQuery: "换更口语").count == 1, "HistoryQuery should match follow-up question.")
        try check(HistoryQuery.filter(reloaded.history, searchQuery: "overwhelming").count == 1, "HistoryQuery should match follow-up answer.")
        try check(HistoryQuery.filter(reloaded.history, searchQuery: "nonexistent-xyz").isEmpty, "HistoryQuery should not match absent query.")

        // 4. HistoryClipboardFormatter formats & omits followUps cleanly
        if let currentItem = reloaded.history.first {
            let formatted = HistoryClipboardFormatter.format(item: currentItem)
            try check(formatted.contains("追问笔记"), "Clipboard output should include 追问笔记 section.")
            try check(formatted.contains("Q: 换更口语的说法"), "Clipboard output should include Q: line.")
            try check(formatted.contains("A: 更口语一点可以说 That was overwhelming"), "Clipboard output should include A: line.")
        }

        try reloaded.deleteFollowUp(id: turn.id, fromHistoryItemID: savedItem.id)
        let reloadedAfterDelete = LocalReadingRepository(fileStore: fileStore)
        try check(reloadedAfterDelete.history.first?.followUps.isEmpty == true, "deleteFollowUp did not persist.")
        if let clearedItem = reloadedAfterDelete.history.first {
            let formattedWithoutFollowUps = HistoryClipboardFormatter.format(item: clearedItem)
            try check(!formattedWithoutFollowUps.contains("追问笔记"), "Clipboard output should omit 追问笔记 when followUps is empty.")
        }

        // 5. PreviewAIClient.askFollowUp deterministic response
        let followUpRequest = FollowUpRequest(
            selectedText: "a lot to take in",
            surroundingContext: doc.textContent,
            explanationSummary: lookupRes.chineseExplanation,
            grammarNotes: lookupRes.grammarAnalysis,
            naturalExpressionNotes: lookupRes.naturalExpressionNotes,
            previousTurns: [],
            question: "给两个生活例句",
            documentKind: .text
        )
        let previewAnswer = try await PreviewAIClient().askFollowUp(followUpRequest, apiKey: "")
        try check(!previewAnswer.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty, "PreviewAIClient.askFollowUp must return non-empty answer.")
    }

    private static func readerPreferencesSpeechFieldsRoundTripWithoutBreakingTypographyReset() throws {
        let defaultsSuiteName = "NativeSpeakerCoreChecks-R86Prefs-\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: defaultsSuiteName)!
        defer {
            defaults.removePersistentDomain(forName: defaultsSuiteName)
        }

        // 1. Legacy R85 JSON missing speechEngine / speechStyle / speechCustomConfiguration
        let legacyJSON = """
        {
          "fontFamily": "serif",
          "fontSize": 18,
          "lineSpacing": "relaxed",
          "contentWidth": "wide",
          "paperTone": "warmPaper",
          "speechAccent": "uk",
          "speechRate": "slow"
        }
        """.data(using: .utf8)!
        defaults.set(legacyJSON, forKey: "NativeSpeakerReader.readerPreferences")

        let store = ReadingStateStore(defaults: defaults)
        let migrated = store.loadReaderPreferences()
        try check(migrated.fontFamily == .serif && migrated.speechAccent == .uk, "Legacy typography/speech fields should decode.")
        try check(migrated.speechEngine == .systemOffline, "Missing speechEngine should default to .systemOffline.")
        try check(migrated.speechStyle == .conversational, "Missing speechStyle should default to .conversational.")
        try check(migrated.speechCustomConfiguration == .default, "Missing speechCustomConfiguration should default cleanly.")

        // 2. Round-trip new R86 speech fields
        let customConfig = SpeechCustomConfiguration(baseURL: "  https://tts.example.com/v1  ", model: " custom-tts ", voice: " nova ")
        var prefs = ReaderPreferences.default
        prefs.speechEngine = .gemini
        prefs.speechStyle = .warmNarrative
        prefs.speechAccent = .uk
        prefs.speechRate = .brisk
        prefs.speechCustomConfiguration = customConfig

        try check(!prefs.hasCustomTypography, "Changing speech engine/style/custom config must NOT mark typography as customized.")

        store.saveReaderPreferences(prefs)
        let reloaded = store.loadReaderPreferences()
        try check(reloaded.speechEngine == .gemini, "speechEngine did not round-trip.")
        try check(reloaded.speechStyle == .warmNarrative, "speechStyle did not round-trip.")
        try check(reloaded.speechCustomConfiguration == customConfig.normalized, "speechCustomConfiguration did not round-trip normalized.")

        // 3. resetTypographyDefaults preserves ALL speech fields
        var mixed = reloaded
        mixed.fontFamily = .serif
        mixed.fontSize = 20
        mixed.paperTone = .warmPaper
        try check(mixed.hasCustomTypography, "Mixed preferences should report hasCustomTypography == true.")
        mixed.resetTypographyDefaults()
        try check(!mixed.hasCustomTypography, "resetTypographyDefaults should clear typography customizations.")
        try check(mixed.speechEngine == .gemini, "resetTypographyDefaults must preserve speechEngine.")
        try check(mixed.speechStyle == .warmNarrative, "resetTypographyDefaults must preserve speechStyle.")
        try check(mixed.speechAccent == .uk, "resetTypographyDefaults must preserve speechAccent.")
        try check(mixed.speechRate == .brisk, "resetTypographyDefaults must preserve speechRate.")
        try check(mixed.speechCustomConfiguration == customConfig.normalized, "resetTypographyDefaults must preserve speechCustomConfiguration.")
    }

    // MARK: - R87 TDD Checks

    private static func providerRegistryCoversAllPresetsRegionsAndHealsLegacyDeepSeek() throws {
        let expectedIDs = [
            "openai",
            "deepseek",
            "gemini",
            "anthropic",
            "kimi-moonshot",
            "qwen-dashscope",
            "glm-zhipu",
            "minimax",
            "openrouter",
            "siliconflow",
            "openai-compatible-custom"
        ]
        try check(AIProviderPreset.all.map(\.id) == expectedIDs, "AIProviderPreset.all must expose all 11 presets in exact order.")
        try check(AIProviderPreset.deepSeek.configuration.model == "deepseek-flash", "DeepSeek default model must be deepseek-flash.")
        try check(AIProviderPreset.deepSeek.recommendedModels.map(\.id) == ["deepseek-flash", "deepseek-v4-pro"], "DeepSeek recommended models mismatch.")

        // Dual-region URL matching (China + Global)
        let dualRegionExpectations: [(preset: AIProviderPreset, urls: [String])] = [
            (.kimi, ["https://api.moonshot.cn/v1", "https://api.moonshot.ai/v1"]),
            (.minimax, ["https://api.minimaxi.com/v1", "https://api.minimax.io/v1"]),
            (.glmZhipu, ["https://open.bigmodel.cn/api/paas/v4", "https://api.z.ai/api/paas/v4"]),
            (.qwen, ["https://dashscope.aliyuncs.com/compatible-mode/v1", "https://dashscope-intl.aliyuncs.com/compatible-mode/v1"]),
            (.siliconFlow, ["https://api.siliconflow.cn/v1", "https://api.siliconflow.com/v1"]),
            (.deepSeek, ["https://api.deepseek.com", "https://api.deepseek.com/v1"]),
            (.anthropic, ["https://api.anthropic.com/v1", "https://api.anthropic.com"])
        ]
        for entry in dualRegionExpectations {
            for url in entry.urls {
                let config = AIProviderConfiguration(
                    providerKind: entry.preset.configuration.providerKind,
                    endpointKind: entry.preset.configuration.endpointKind,
                    baseURL: url,
                    model: entry.preset.configuration.model
                )
                try check(
                    AIProviderPreset.matchingPreset(for: config).id == entry.preset.id,
                    "matchingPreset should resolve \(url) to \(entry.preset.id)."
                )
            }
        }

        try check(AIProviderPreset.kimi.activeRegion(for: "https://api.moonshot.cn/v1")?.id == "cn", "Kimi CN region should match cn.")
        try check(AIProviderPreset.kimi.activeRegion(for: "https://api.moonshot.ai/v1")?.id == "global", "Kimi Global region should match global.")
        try check(AIProviderPreset.kimi.consoleURL(for: "https://api.moonshot.cn/v1")?.host == "platform.moonshot.cn", "Kimi CN console URL mismatch.")
        try check(AIProviderPreset.kimi.consoleURL(for: "https://api.moonshot.ai/v1")?.host == "platform.moonshot.ai", "Kimi Global console URL mismatch.")

        // isModified & Reset Default semantics
        var editedDeepSeek = AIProviderPreset.deepSeek.configuration
        try check(!AIProviderPreset.deepSeek.isModified(from: editedDeepSeek), "Unmodified DeepSeek preset should report isModified == false.")
        editedDeepSeek.model = "deepseek-chat"
        try check(AIProviderPreset.deepSeek.isModified(from: editedDeepSeek), "Edited DeepSeek model should enable Reset Default.")
        try check(!AIProviderPreset.custom.isModified(from: AIProviderPreset.custom.configuration), "Custom preset should always report isModified == false.")

        // Legacy DeepSeek healing in AIProviderSettingsStore + AIProviderPresetMemory.reset(for:)
        let root = try makeTemporaryRoot()
        defer { try? FileManager.default.removeItem(at: root) }
        let fileURL = root.appending(path: "AIProviderConfiguration.json")
        let defaultsSuiteName = "NativeSpeakerCoreChecks-R87-Heal-\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: defaultsSuiteName)!
        defer { defaults.removePersistentDomain(forName: defaultsSuiteName) }

        let legacyDeepSeekJSON = """
        {
          "configuration": {
            "providerKind": "openAICompatible",
            "endpointKind": "chatCompletions",
            "baseURL": "https://api.deepseek.com",
            "model": "deepseek-v4-flash"
          },
          "presetMemory": {
            "configurationsByPresetID": {
              "deepseek": {
                "providerKind": "openAICompatible",
                "endpointKind": "chatCompletions",
                "baseURL": "https://api.deepseek.com",
                "model": "deepseek-v4-flash"
              },
              "kimi-moonshot": {
                "providerKind": "openAICompatible",
                "endpointKind": "chatCompletions",
                "baseURL": "https://api.moonshot.ai/v1",
                "model": "kimi-k2.6"
              }
            }
          },
          "selectedPresetID": "deepseek"
        }
        """.data(using: .utf8)!
        try legacyDeepSeekJSON.write(to: fileURL, options: [.atomic])

        let store = AIProviderSettingsStore(defaults: defaults, fileURL: fileURL)
        let loaded = store.load()
        try check(loaded.model == "deepseek-flash", "Legacy deepseek-v4-flash should auto-heal to deepseek-flash, got \(loaded.model).")
        var memory = store.loadPresetMemory()
        try check(memory.configuration(for: .deepSeek).model == "deepseek-flash", "Preset memory deepseek-v4-flash should auto-heal to deepseek-flash.")
        try check(memory.configuration(for: .kimi).model == "kimi-k2.6", "Non-DeepSeek preset memory should stay untouched.")

        // User-chosen custom DeepSeek models must NOT be overwritten
        let userCustomDeepSeek = AIProviderConfiguration(
            providerKind: .openAICompatible,
            endpointKind: .chatCompletions,
            baseURL: "https://api.deepseek.com",
            model: "deepseek-v4-pro"
        )
        try check(AIProviderPreset.healLegacyConfiguration(userCustomDeepSeek).model == "deepseek-v4-pro", "User-chosen deepseek-v4-pro must be preserved.")

        memory.reset(for: AIProviderPreset.kimi.id)
        try check(memory.configuration(for: .kimi) == AIProviderPreset.kimi.configuration.normalized, "reset(for:) should restore factory default configuration.")
    }

    private static func anthropicMessagesAdapterFormatsHeadersAndParsesExplainFollowUpAndPing() async throws {
        func readBody(_ request: URLRequest) -> Data {
            if let body = request.httpBody { return body }
            guard let stream = request.httpBodyStream else { return Data() }
            stream.open()
            defer { stream.close() }
            var data = Data()
            let buffer = UnsafeMutablePointer<UInt8>.allocate(capacity: 4096)
            defer { buffer.deallocate() }
            while stream.hasBytesAvailable {
                let read = stream.read(buffer, maxLength: 4096)
                if read > 0 { data.append(buffer, count: read) } else { break }
            }
            return data
        }

        let bareAnthropic = AIProviderConfiguration(
            providerKind: .openAICompatible,
            endpointKind: .anthropicMessages,
            baseURL: "https://api.anthropic.com",
            model: "claude-haiku-5-5"
        )
        let resolvedBareAnthropicURL = try bareAnthropic.endpointURL().absoluteString
        try check(
            resolvedBareAnthropicURL == "https://api.anthropic.com/v1/messages",
            "Bare Anthropic URL should resolve to /v1/messages, got \(resolvedBareAnthropicURL)."
        )

        let sessionConfig = URLSessionConfiguration.ephemeral
        sessionConfig.protocolClasses = [StubURLProtocol.self]
        let session = URLSession(configuration: sessionConfig)
        let client = OpenAIResponsesClient(configuration: AIProviderPreset.anthropic.configuration, session: session)

        // 1. explain
        let explainJSONPayload = #"{"chineseExplanation":"语气礼貌委婉。","grammarAnalysis":"情态动词缓和语气。","usageScenarios":["职场沟通"],"keyPhrases":["would you mind"],"naturalExpressionNotes":"避免生硬命令。"}"#
        StubURLProtocol.handler = { request in
            try check(request.url?.absoluteString == "https://api.anthropic.com/v1/messages", "Unexpected Anthropic URL: \(request.url?.absoluteString ?? "nil")")
            try check(request.value(forHTTPHeaderField: "x-api-key") == "sk-ant-test-1234", "Anthropic must send x-api-key header.")
            try check(request.value(forHTTPHeaderField: "anthropic-version") == "2023-06-01", "Anthropic must send anthropic-version: 2023-06-01.")
            try check(request.value(forHTTPHeaderField: "Authorization") == nil, "Anthropic must NOT send Authorization header.")

            let body = try JSONSerialization.jsonObject(with: readBody(request)) as? [String: Any]
            try check(body?["model"] as? String == "claude-haiku-5-5", "Anthropic model mismatch.")
            try check(body?["max_tokens"] as? Int == 1536, "Anthropic explain max_tokens should be 1536.")

            let responseObj: [String: Any] = [
                "content": [["type": "text", "text": explainJSONPayload]]
            ]
            let data = try JSONSerialization.data(withJSONObject: responseObj)
            let response = HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: ["Content-Type": "application/json"])!
            return (response, data)
        }
        let explainResult = try await client.explain(
            LookupRequest(selectedText: "Would you mind...", surroundingContext: "Would you mind opening the window?", documentKind: .text),
            apiKey: "sk-ant-test-1234"
        )
        try check(explainResult.keyPhrases == ["would you mind"], "Anthropic explain did not decode content blocks.")

        // 2. askFollowUp
        StubURLProtocol.handler = { request in
            let body = try JSONSerialization.jsonObject(with: readBody(request)) as? [String: Any]
            try check(body?["max_tokens"] as? Int == 1536, "Anthropic askFollowUp max_tokens should be 1536.")
            let responseObj: [String: Any] = [
                "content": [["type": "text", "text": "更口语的说法可以说 Could you open the window?"]]
            ]
            let data = try JSONSerialization.data(withJSONObject: responseObj)
            let response = HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: ["Content-Type": "application/json"])!
            return (response, data)
        }
        let followUpAnswer = try await client.askFollowUp(
            FollowUpRequest(
                selectedText: "Would you mind...",
                surroundingContext: "Would you mind opening the window?",
                explanationSummary: "委婉请求。",
                grammarNotes: "固定搭配。",
                naturalExpressionNotes: "礼貌。",
                previousTurns: [],
                question: "换更口语的说法",
                documentKind: .text
            ),
            apiKey: "sk-ant-test-1234"
        )
        try check(followUpAnswer.contains("Could you open the window"), "Anthropic askFollowUp did not decode plain text.")

        // 3. testConnection
        StubURLProtocol.handler = { request in
            let body = try JSONSerialization.jsonObject(with: readBody(request)) as? [String: Any]
            try check(body?["max_tokens"] as? Int == 128, "Anthropic testConnection max_tokens should be 128.")
            let responseObj: [String: Any] = [
                "content": [["type": "text", "text": "OK"]]
            ]
            let data = try JSONSerialization.data(withJSONObject: responseObj)
            let response = HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: ["Content-Type": "application/json"])!
            return (response, data)
        }
        let ping = try await client.testConnection(apiKey: "sk-ant-test-1234")
        try check(ping.latencyMilliseconds >= 1, "Anthropic ping latency must be positive.")
        try check(ping.model == "claude-haiku-5-5", "Anthropic ping model mismatch.")
    }

    private static func lightweightConnectionPingSucceedsForResponsesChatAndReasoningModels() async throws {
        func readBody(_ request: URLRequest) -> Data {
            if let body = request.httpBody { return body }
            guard let stream = request.httpBodyStream else { return Data() }
            stream.open()
            defer { stream.close() }
            var data = Data()
            let buffer = UnsafeMutablePointer<UInt8>.allocate(capacity: 4096)
            defer { buffer.deallocate() }
            while stream.hasBytesAvailable {
                let read = stream.read(buffer, maxLength: 4096)
                if read > 0 { data.append(buffer, count: read) } else { break }
            }
            return data
        }

        let sessionConfig = URLSessionConfiguration.ephemeral
        sessionConfig.protocolClasses = [StubURLProtocol.self]
        let session = URLSession(configuration: sessionConfig)

        // 1. Responses lightweight ping
        let responsesClient = OpenAIResponsesClient(configuration: .defaultOpenAI, session: session)
        StubURLProtocol.handler = { request in
            let body = try JSONSerialization.jsonObject(with: readBody(request)) as? [String: Any]
            let input = body?["input"] as? String ?? ""
            try check(input == "Reply with OK.", "Ping must send lightweight 'Reply with OK.' prompt, got \(input)")
            try check(!input.contains("senior English reading coach"), "Ping must NOT send the 40-line coaching template.")
            try check(abs(request.timeoutInterval - 15) < 0.1, "Ping timeoutInterval should be 15s.")

            let data = Data(#"{"output_text":"OK"}"#.utf8)
            let response = HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: ["Content-Type": "application/json"])!
            return (response, data)
        }
        let responsesPing = try await responsesClient.testConnection(apiKey: "sk-openai-1234")
        try check(responsesPing.latencyMilliseconds >= 1 && responsesPing.model == "gpt-6-luna", "Responses ping failed.")

        // 2. Chat Completions reasoning model (content == "" with non-empty reasoning_content)
        let reasoningClient = OpenAIResponsesClient(configuration: AIProviderPreset.deepSeek.configuration, session: session)
        StubURLProtocol.handler = { request in
            let body = try JSONSerialization.jsonObject(with: readBody(request)) as? [String: Any]
            let messages = body?["messages"] as? [[String: Any]]
            let userContent = messages?.first?["content"] as? String ?? ""
            try check(userContent == "Reply with OK.", "Chat ping must send 'Reply with OK.'.")

            let data = Data(#"{"choices":[{"message":{"role":"assistant","content":"","reasoning_content":"User wants OK."}}]}"#.utf8)
            let response = HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: ["Content-Type": "application/json"])!
            return (response, data)
        }
        let reasoningPing = try await reasoningClient.testConnection(apiKey: "sk-ds-1234")
        try check(reasoningPing.latencyMilliseconds >= 1 && reasoningPing.model == "deepseek-flash", "Reasoning model ping with empty content and non-empty reasoning_content should succeed.")

        // 3. Redaction of sk-, AIza, xai-, and Bearer tokens on HTTP failure
        StubURLProtocol.handler = { request in
            let payload = #"{"error":{"message":"Bad sk-leak9999 AIzaLeakSecret99 xai-leak-888888 and Bearer eyJhbGciOiJIUzI1NiJ9token"}}"#
            let response = HTTPURLResponse(url: request.url!, statusCode: 401, httpVersion: nil, headerFields: nil)!
            return (response, Data(payload.utf8))
        }
        do {
            _ = try await reasoningClient.testConnection(apiKey: "sk-ds-1234")
            throw CheckFailure("401 ping must throw requestFailed.")
        } catch let error as AIClientError {
            guard case .requestFailed(401, let message) = error else {
                throw CheckFailure("Expected requestFailed(401, _), got \(error).")
            }
            try check(!message.contains("sk-leak9999"), "Ping error leaked sk- key: \(message)")
            try check(!message.contains("AIzaLeakSecret99"), "Ping error leaked AIza key: \(message)")
            try check(!message.contains("xai-leak-888888"), "Ping error leaked xai- key: \(message)")
            try check(!message.contains("eyJhbGciOiJIUzI1NiJ9token"), "Ping error leaked Bearer token: \(message)")
        }
    }

    private static func modelDiscoveryClientFetchesFiltersAndNormalizesModels() async throws {
        let sessionConfig = URLSessionConfiguration.ephemeral
        sessionConfig.protocolClasses = [StubURLProtocol.self]
        let session = URLSession(configuration: sessionConfig)
        let client = AIModelDiscoveryClient(session: session)

        // 1. OpenAI-compatible filtering
        let openAIConfig = AIProviderPreset.openAI.configuration
        let openAIModelsURL = try AIModelDiscoveryClient.modelsEndpointURL(for: openAIConfig).absoluteString
        try check(
            openAIModelsURL == "https://api.openai.com/v1/models",
            "OpenAI models endpoint URL mismatch."
        )
        StubURLProtocol.handler = { request in
            try check(request.httpMethod == "GET", "Models discovery must use GET.")
            try check(request.value(forHTTPHeaderField: "Authorization") == "Bearer sk-openai-test", "Missing Bearer auth for /models.")
            let payload = """
            {
              "data": [
                {"id": "whisper-1"},
                {"id": "text-embedding-3-small"},
                {"id": "dall-e-3"},
                {"id": "gpt-6-luna"},
                {"id": "gpt-4.1-mini"},
                {"id": "gpt-6-luna"}
              ]
            }
            """.data(using: .utf8)!
            let response = HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
            return (response, payload)
        }
        let openAIModels = try await client.fetchModels(configuration: openAIConfig, apiKey: "sk-openai-test")
        try check(!openAIModels.contains("whisper-1") && !openAIModels.contains("text-embedding-3-small") && !openAIModels.contains("dall-e-3"), "Non-chat models must be filtered out.")
        try check(openAIModels == ["gpt-6-luna", "gpt-4.1-mini"], "OpenAI discovered models should deduplicate and prioritize recommended models, got \(openAIModels).")

        // 2. Gemini stripping "models/" prefix
        let geminiConfig = AIProviderPreset.gemini.configuration
        StubURLProtocol.handler = { request in
            try check(request.url?.absoluteString == "https://generativelanguage.googleapis.com/v1beta/openai/models", "Unexpected Gemini models URL: \(request.url?.absoluteString ?? "nil")")
            let payload = """
            {
              "data": [
                {"id": "models/gemini-2.5-pro"},
                {"id": "models/gemini-2.5-flash"},
                {"id": "models/text-embedding-004"}
              ]
            }
            """.data(using: .utf8)!
            let response = HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
            return (response, payload)
        }
        let geminiModels = try await client.fetchModels(configuration: geminiConfig, apiKey: "AIza-gemini-test")
        try check(geminiModels.contains("gemini-2.5-flash") && geminiModels.contains("gemini-2.5-pro"), "Gemini should strip models/ prefix, got \(geminiModels).")
        try check(!geminiModels.contains(where: { $0.hasPrefix("models/") }), "Gemini IDs must not keep models/ prefix.")
        try check(!geminiModels.contains(where: { $0.contains("embedding") }), "Gemini embeddings must be filtered out.")

        // 3. Anthropic x-api-key header + /v1/models
        let bareAnthropic = AIProviderConfiguration(
            providerKind: .openAICompatible,
            endpointKind: .anthropicMessages,
            baseURL: "https://api.anthropic.com",
            model: "claude-haiku-5-5"
        )
        StubURLProtocol.handler = { request in
            try check(request.url?.absoluteString == "https://api.anthropic.com/v1/models", "Bare Anthropic models URL should be /v1/models.")
            try check(request.value(forHTTPHeaderField: "x-api-key") == "sk-ant-models", "Anthropic /models must send x-api-key.")
            try check(request.value(forHTTPHeaderField: "anthropic-version") == "2023-06-01", "Anthropic /models must send anthropic-version.")
            try check(request.value(forHTTPHeaderField: "Authorization") == nil, "Anthropic /models must NOT send Authorization.")
            let payload = #"{"data":[{"id":"claude-sonnet-5-5"},{"id":"claude-haiku-5-5"}]}"#.data(using: .utf8)!
            let response = HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
            return (response, payload)
        }
        let anthropicModels = try await client.fetchModels(configuration: bareAnthropic, apiKey: "sk-ant-models")
        try check(anthropicModels == ["claude-haiku-5-5", "claude-sonnet-5-5"], "Anthropic models mismatch: \(anthropicModels).")
    }

    private static func chineseDiagnosticsClassify402Region401Model400AndExposeRedactedRawDetail() throws {
        let deepSeekConfig = AIProviderPreset.deepSeek.configuration
        let balanceDiag = AIProviderDiagnostics.diagnose(
            AIClientError.requestFailed(402, "Insufficient Balance for API usage"),
            configuration: deepSeekConfig
        )
        try check(balanceDiag.title == "账户余额或 API 额度不足 (402)", "402 title mismatch: \(balanceDiag.title)")
        try check(balanceDiag.rawDetail?.contains("Insufficient Balance") == true, "402 rawDetail must include server reason.")

        let kimiDiag = AIProviderDiagnostics.diagnose(
            AIClientError.requestFailed(401, "Invalid Authentication"),
            configuration: AIProviderPreset.kimi.configuration
        )
        try check(kimiDiag.title == "API Key 无效或无访问权限 (401)", "401 title mismatch.")
        try check(
            kimiDiag.suggestions.first?.contains("China") == true && kimiDiag.suggestions.first?.contains("Global") == true,
            "Dual-region 401 first suggestion must mention switching China/Global region."
        )

        let model400Diag = AIProviderDiagnostics.diagnose(
            AIClientError.requestFailed(400, "Model Not Exist for key sk-leak-123456"),
            configuration: deepSeekConfig
        )
        try check(model400Diag.title == "模型名称不受支持或不存在 (400)", "400 Model Not Exist must classify as model-not-found: \(model400Diag.title)")
        try check(!model400Diag.suggestions.joined(separator: " ").contains("Responses"), "Model Not Exist on Chat Completions preset must NOT suggest Responses.")
        try check(model400Diag.rawDetail?.contains("sk-leak-123456") != true, "rawDetail must redact embedded sk- keys.")
        try check(model400Diag.rawDetail?.contains("[redacted API key]") == true, "rawDetail should show redaction marker.")
    }

    private static func thinkingBlocksAndPresetIDDiagnosticsAndLoadBalancer502Guard() async throws {
        // 1. Thinking block containing '{...}' must not break ExplanationResultParser JSON extraction
        let thoughtWrappedJSON = """
        <think>
        Wait, the schema expects {"draft": 1} — let's write clear Chinese explanation instead.
        </think>
        {
          "chineseExplanation": "这里表示不用放在心上。",
          "grammarAnalysis": "口语简短回应。",
          "usageScenarios": ["日常道歉回应"],
          "keyPhrases": ["No worries"],
          "naturalExpressionNotes": "语气轻松自然。"
        }
        """
        let parsed = try ExplanationResultParser.parseGeneratedText(thoughtWrappedJSON)
        try check(
            parsed.chineseExplanation == "这里表示不用放在心上。" && parsed.keyPhrases == ["No worries"],
            "Leading <think> block with braces broke structured JSON parsing: \(parsed)"
        )

        // 2. Follow-up plain text strips <think>...</think>
        let sessionConfig = URLSessionConfiguration.ephemeral
        sessionConfig.protocolClasses = [StubURLProtocol.self]
        let session = URLSession(configuration: sessionConfig)
        let client = OpenAIResponsesClient(configuration: AIProviderPreset.deepSeek.configuration, session: session)
        StubURLProtocol.handler = { request in
            let payload = #"{"choices":[{"message":{"role":"assistant","content":"<think>Thinking step...</think>\n更自然的口语是 No big deal."}}]}"#
            let response = HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
            return (response, Data(payload.utf8))
        }
        let followUp = try await client.askFollowUp(
            FollowUpRequest(
                selectedText: "No worries.",
                surroundingContext: "A: Sorry! B: No worries.",
                explanationSummary: "没关系。",
                grammarNotes: "固定搭配。",
                naturalExpressionNotes: "口语。",
                question: "换更口语的说法",
                documentKind: .text
            ),
            apiKey: "sk-ds-test"
        )
        try check(!followUp.contains("<think>") && followUp == "更自然的口语是 No big deal.", "Follow-up leaked <think> block: \(followUp)")

        // 3. x-api-key header redaction
        let redactedHeader = AISecretRedactor.redact("Rejected x-api-key: ant_secret_987654321 in proxy")
        try check(!redactedHeader.contains("ant_secret_987654321"), "AISecretRedactor leaked x-api-key secret: \(redactedHeader)")

        // 4. Edited Base URL on Kimi preset still preserves Kimi identity & China/Global hint when presetID is supplied
        let editedKimi = AIProviderConfiguration(
            providerKind: .openAICompatible,
            endpointKind: .chatCompletions,
            baseURL: "https://custom-proxy.example/kimi/v1",
            model: "kimi-k3.1-pro-highspeed"
        )
        let kimiWithPresetID = AIProviderDiagnostics.diagnose(
            AIClientError.requestFailed(401, "Unauthorized"),
            configuration: editedKimi,
            presetID: AIProviderPreset.kimi.id
        )
        try check(kimiWithPresetID.summary.contains("Kimi / Moonshot"), "presetID should preserve Kimi provider name even with edited Base URL.")
        try check(
            kimiWithPresetID.suggestions.first?.contains("China") == true,
            "presetID should preserve Kimi dual-region hint even with edited Base URL."
        )

        // 5. 502 Bad Gateway mentioning "load balancer" must NOT misclassify as 402 insufficient balance
        let loadBalancer502 = AIProviderDiagnostics.diagnose(
            AIClientError.requestFailed(502, "Bad Gateway: upstream load balancer connection reset"),
            configuration: AIProviderPreset.deepSeek.configuration
        )
        try check(
            loadBalancer502.title == "服务商限流或暂时繁忙 (502)",
            "502 load balancer error was misclassified as: \(loadBalancer502.title)"
        )
    }

    private static func speechAPIKeyStoreSharesBothOpenAIAndGeminiProviderKeysSafely() throws {
        let keychain = InMemoryKeychainStore()
        let speechStore = SpeechAPIKeyStore(secretStore: keychain)
        let providerStore = ProviderAPIKeyStore(secretStore: keychain)

        try providerStore.saveKey("AIza-shared-gemini-key", forPresetID: AIProviderPreset.gemini.id)
        let sharedGemini = try speechStore.effectiveKey(for: .gemini, providerKeyStore: providerStore)
        try check(sharedGemini?.key == "AIza-shared-gemini-key" && sharedGemini?.usesSharedProviderKey == true, "Gemini speech should reuse api-key.gemini when no dedicated speech key is saved.")

        try speechStore.saveDedicatedKey("AIza-dedicated-speech-key", for: .gemini)
        let dedicatedGemini = try speechStore.effectiveKey(for: .gemini, providerKeyStore: providerStore)
        try check(dedicatedGemini?.key == "AIza-dedicated-speech-key" && dedicatedGemini?.usesSharedProviderKey == false, "Dedicated Gemini speech key must override shared api-key.gemini.")

        try speechStore.deleteDedicatedKey(for: .gemini)
        let fallbackGemini = try speechStore.effectiveKey(for: .gemini, providerKeyStore: providerStore)
        try check(fallbackGemini?.key == "AIza-shared-gemini-key" && fallbackGemini?.usesSharedProviderKey == true, "Deleting dedicated Gemini speech key must fall back to api-key.gemini.")
        let geminiProviderKeyAfterDelete = try providerStore.readKey(forPresetID: AIProviderPreset.gemini.id)
        try check(geminiProviderKeyAfterDelete == "AIza-shared-gemini-key", "Deleting dedicated Gemini speech key must NEVER delete api-key.gemini.")

        try providerStore.saveKey("sk-shared-openai-key", forPresetID: AIProviderPreset.openAI.id)
        let sharedOpenAI = try speechStore.effectiveKey(for: .openAI, providerKeyStore: providerStore)
        try check(sharedOpenAI?.key == "sk-shared-openai-key" && sharedOpenAI?.usesSharedProviderKey == true, "OpenAI speech should reuse api-key.openai.")
    }

    private static func aiValidationAndLegacyConfigurationRemainBackwardsCompatible() throws {
        let root = try makeTemporaryRoot()
        defer { try? FileManager.default.removeItem(at: root) }
        let fileURL = root.appending(path: "AIProviderConfiguration.json")
        let defaultsSuiteName = "NativeSpeakerCoreChecks-R87-Legacy-\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: defaultsSuiteName)!
        defer { defaults.removePersistentDomain(forName: defaultsSuiteName) }

        // Legacy R31-style configuration JSON (bare AIProviderConfiguration without presetMemory/selectedPresetID)
        let legacyR31 = AIProviderConfiguration(
            providerKind: .openAICompatible,
            endpointKind: .chatCompletions,
            baseURL: "https://api.moonshot.ai/v1",
            model: "kimi-k2.6"
        )
        try JSONEncoder().encode(legacyR31).write(to: fileURL, options: [.atomic])
        let store = AIProviderSettingsStore(defaults: defaults, fileURL: fileURL)
        try check(store.load() == legacyR31, "Legacy R31 configuration JSON must load without data loss.")
        try check(store.loadSelectedPresetID(matching: legacyR31) == AIProviderPreset.kimi.id, "Global Kimi URL must resolve to kimi-moonshot preset ID.")

        // Per-preset Keychain isolation across all 11 presets
        let keychain = InMemoryKeychainStore()
        let keyStore = ProviderAPIKeyStore(secretStore: keychain)
        for (index, preset) in AIProviderPreset.all.enumerated() {
            try keyStore.saveKey("key-\(index)-\(preset.id)", forPresetID: preset.id)
        }
        for (index, preset) in AIProviderPreset.all.enumerated() {
            let readBack = try keyStore.readKey(forPresetID: preset.id)
            try check(readBack == "key-\(index)-\(preset.id)", "Per-preset Keychain slot collided for \(preset.id).")
        }
    }

    // MARK: - R88 TDD Checks

    private static func twoGroupRegistryUpdatesDefaultsLocksProtocolsAndHealsDataDrivenAliases() throws {
        try check(AIProviderCategory.allCases == [.official, .proxyAndCustom], "AIProviderCategory must have exactly 2 groups.")
        try check(!AIProviderCategory.official.chineseHint.isEmpty && !AIProviderCategory.proxyAndCustom.chineseHint.isEmpty, "Each AIProviderCategory must provide a Chinese hint.")

        let expectedIDs = [
            "openai",
            "deepseek",
            "gemini",
            "anthropic",
            "kimi-moonshot",
            "qwen-dashscope",
            "glm-zhipu",
            "minimax",
            "openrouter",
            "siliconflow",
            "openai-compatible-custom"
        ]
        try check(AIProviderPreset.all.map(\.id) == expectedIDs, "All 11 preset IDs must remain preserved in order.")
        try check(AIProviderPreset.presets(in: .official).count == 8, "Official group must contain 8 providers.")
        try check(
            AIProviderPreset.presets(in: .proxyAndCustom).map(\.id) == ["openrouter", "siliconflow", "openai-compatible-custom"],
            "Proxy & Custom group must contain openrouter, siliconflow, and openai-compatible-custom."
        )

        // Late-2026 default models & recommended models
        try check(AIProviderPreset.openAI.configuration.model == "gpt-6-luna", "OpenAI default model must be gpt-6-luna.")
        try check(AIProviderPreset.deepSeek.configuration.model == "deepseek-flash", "DeepSeek default model must be deepseek-flash.")
        try check(!AIProviderPreset.deepSeek.recommendedModels.map(\.id).contains("deepseek-chat"), "Retired deepseek-chat must be absent from DeepSeek recommendedModels.")
        try check(AIProviderPreset.gemini.configuration.model == "gemini-3.8-flash", "Gemini default model must be gemini-3.8-flash.")
        let geminiRecommendedIDs = AIProviderPreset.gemini.recommendedModels.map(\.id)
        try check(
            geminiRecommendedIDs.contains("gemini-4-hydrogen")
                && geminiRecommendedIDs.contains("gemini-4-neon")
                && geminiRecommendedIDs.contains("gemini-4-carbon"),
            "Gemini recommendedModels must include Gemini 4 lineup."
        )
        try check(AIProviderPreset.qwen.configuration.model == "qwen3.6-flash", "Qwen default model must be qwen3.6-flash.")
        try check(AIProviderPreset.openRouter.configuration.model == "google/gemini-3.8-flash", "OpenRouter default model must be google/gemini-3.8-flash.")
        try check(AIProviderPreset.siliconFlow.configuration.model == "deepseek-ai/DeepSeek-V4.1-Flash", "SiliconFlow default model must be deepseek-ai/DeepSeek-V4.1-Flash.")

        // Protocol lock on non-custom presets + plain-Chinese descriptions
        for preset in AIProviderPreset.all {
            if preset.id == AIProviderPreset.custom.id {
                try check(preset.allowsProtocolSelection == true, "Custom preset must allow protocol selection.")
            } else {
                try check(preset.allowsProtocolSelection == false, "Preset \(preset.id) must lock protocol selection.")
            }
        }
        for endpointKind in AIEndpointKind.allCases {
            try check(!endpointKind.plainChineseDescription.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty, "AIEndpointKind \(endpointKind.rawValue) missing plainChineseDescription.")
        }

        // Declarative deprecatedModelAliases auto-healing vs custom model preservation
        let healedExpectations: [(preset: AIProviderPreset, oldModel: String, expectedModel: String)] = [
            (.deepSeek, "deepseek-v4-flash", "deepseek-flash"),
            (.deepSeek, "deepseek-chat", "deepseek-flash"),
            (.gemini, "gemini-2.5-flash", "gemini-3.8-flash"),
            (.openAI, "gpt-4.1-mini", "gpt-6-luna")
        ]
        for item in healedExpectations {
            var config = item.preset.configuration
            config.model = item.oldModel
            let healed = AIProviderPreset.healLegacyConfiguration(config)
            try check(healed.model == item.expectedModel, "Expected \(item.oldModel) to heal to \(item.expectedModel), got \(healed.model).")
        }

        let preservedCustomModels: [(preset: AIProviderPreset, model: String)] = [
            (.deepSeek, "deepseek-v4-pro"),
            (.gemini, "gemini-4-neon"),
            (.openAI, "gpt-6.2-sol"),
            (.kimi, "kimi-k2.6")
        ]
        for item in preservedCustomModels {
            var config = item.preset.configuration
            config.model = item.model
            let healed = AIProviderPreset.healLegacyConfiguration(config)
            try check(healed.model == item.model, "Custom/user-chosen model \(item.model) must NOT be overwritten.")
        }
    }

    private static func modelCatalogCachePersistsChatAndTTSModelsMatchesBaseURLAndRespectsTTL() throws {
        let root = try makeTemporaryRoot()
        defer { try? FileManager.default.removeItem(at: root) }
        let fileStore = FileStore(rootDirectory: root)
        let cache = AIModelCatalogCache(fileStore: fileStore)

        let now = Date()
        cache.save(
            models: ["gemini-3.8-flash", "gemini-4-neon"],
            ttsModels: ["gemini-3.8-flash-lite-tts", "gemini-4-flash-tts"],
            forPresetID: AIProviderPreset.gemini.id,
            baseURL: AIProviderPreset.gemini.configuration.baseURL,
            fetchedAt: now
        )
        cache.save(
            models: ["kimi-k3.1-pro-highspeed"],
            ttsModels: [],
            forPresetID: AIProviderPreset.kimi.id,
            baseURL: "https://api.moonshot.cn/v1",
            fetchedAt: now
        )

        let geminiReloaded = cache.entry(
            forPresetID: AIProviderPreset.gemini.id,
            baseURL: "HTTPS://generativelanguage.googleapis.com/v1beta/openai/"
        )
        try check(
            geminiReloaded?.models == ["gemini-3.8-flash", "gemini-4-neon"]
                && geminiReloaded?.ttsModels == ["gemini-3.8-flash-lite-tts", "gemini-4-flash-tts"],
            "Reloaded Gemini cache should normalize trailing slash & case and preserve chat + tts models."
        )

        let wrongRegion = cache.entry(
            forPresetID: AIProviderPreset.kimi.id,
            baseURL: "https://api.moonshot.ai/v1"
        )
        try check(wrongRegion == nil, "Different region baseURL must not hit cached CN models.")

        if let entry = geminiReloaded {
            try check(cache.isFresh(entry: entry, now: now.addingTimeInterval(23 * 3600)), "Entry inside 24h TTL should be fresh.")
            try check(!cache.isFresh(entry: entry, now: now.addingTimeInterval(25 * 3600)), "Entry past 24h TTL should be stale.")
            try check(!cache.isFresh(entry: entry, now: now.addingTimeInterval(-60)), "Future-timestamp entry should be treated as stale.")
        } else {
            throw CheckFailure("Missing reloaded Gemini entry.")
        }
        let emptyEntry = CachedModelCatalogEntry(baseURL: "https://api.example.com/v1", models: [], ttsModels: [], fetchedAt: now)
        try check(!cache.isFresh(entry: emptyEntry, now: now), "Empty catalog entry must never be treated as fresh.")

        // Legacy JSON missing ttsModels decodes cleanly
        let legacyCacheJSON = """
        {
          "openai": {
            "baseURL": "https://api.openai.com/v1",
            "models": ["gpt-6-luna"],
            "fetchedAt": 0
          }
        }
        """.data(using: .utf8)!
        let decodedLegacy = try JSONDecoder().decode([String: CachedModelCatalogEntry].self, from: legacyCacheJSON)
        try check(decodedLegacy["openai"]?.ttsModels.isEmpty == true, "Legacy CachedModelCatalogEntry without ttsModels must decode with [].")

        cache.clear(forPresetID: AIProviderPreset.kimi.id)
        try check(cache.entry(forPresetID: AIProviderPreset.kimi.id, baseURL: "https://api.moonshot.cn/v1") == nil, "Cleared preset entry should be removed.")
        try check(cache.entry(forPresetID: AIProviderPreset.gemini.id, baseURL: AIProviderPreset.gemini.configuration.baseURL) != nil, "Clearing one preset must preserve others.")
    }

    private static func modelDiscoveryClientSplitsChatAndTTSAndFiltersImageVideoLiveModels() async throws {
        let sessionConfig = URLSessionConfiguration.ephemeral
        sessionConfig.protocolClasses = [StubURLProtocol.self]
        let session = URLSession(configuration: sessionConfig)
        let client = AIModelDiscoveryClient(session: session)

        StubURLProtocol.handler = { request in
            let payload = """
            {
              "data": [
                {"id": "models/gemini-4-neon"},
                {"id": "models/gemini-3.8-flash"},
                {"id": "models/gemini-4-flash-tts"},
                {"id": "models/gemini-3.8-flash-lite-tts"},
                {"id": "models/gemini-4-live"},
                {"id": "models/imagen-4.0"},
                {"id": "models/veo-3.0"},
                {"id": "models/text-embedding-004"}
              ]
            }
            """.data(using: .utf8)!
            let response = HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
            return (response, payload)
        }

        let catalog = try await client.fetchModelCatalog(
            configuration: AIProviderPreset.gemini.configuration,
            apiKey: "AIza-test-catalog"
        )
        try check(
            catalog.chatModels == ["gemini-3.8-flash", "gemini-4-neon"],
            "chatModels should keep only chat models and exclude tts/live/imagen/veo/embedding, got \(catalog.chatModels)"
        )
        try check(
            catalog.ttsModels == ["gemini-3.8-flash-lite-tts", "gemini-4-flash-tts"],
            "ttsModels should capture prioritized TTS models, got \(catalog.ttsModels)"
        )
    }

    private static func unsupportedModel400DiagnosticClassifiesCorrectlyAndSuggestsDefaultModel() throws {
        var failingDeepSeek = AIProviderPreset.deepSeek.configuration
        failingDeepSeek.model = "DeepSeek-V4.1-Flash-1214"

        let diag = AIProviderDiagnostics.diagnose(
            AIClientError.requestFailed(
                400,
                "The supported API model names are deepseek-flash, deepseek-v4-pro, but you passed DeepSeek-V4.1-Flash-1214 for sk-secret-leak999."
            ),
            configuration: failingDeepSeek,
            presetID: AIProviderPreset.deepSeek.id
        )
        try check(diag.title == "模型名称不受支持或不存在 (400)", "Unsupported model 400 classified wrongly: \(diag.title)")
        try check(diag.suggestedModel == "deepseek-flash", "Expected suggestedModel == deepseek-flash, got \(String(describing: diag.suggestedModel))")
        try check(diag.suggestions.first?.contains("deepseek-flash") == true, "First suggestion should mention deepseek-flash.")
        try check(!diag.suggestions.joined(separator: " ").contains("Responses"), "Should not misclassify as Responses protocol mismatch.")
        try check(diag.rawDetail?.contains("sk-secret-leak999") != true && diag.rawDetail?.contains("[redacted API key]") == true, "rawDetail must redact leaked secrets.")

        var customFailing = AIProviderPreset.custom.configuration
        customFailing.baseURL = "https://gateway.example/v1"
        customFailing.model = "bad-custom-model"
        let customDiag = AIProviderDiagnostics.diagnose(
            AIClientError.requestFailed(400, "Unsupported model bad-custom-model"),
            configuration: customFailing,
            presetID: AIProviderPreset.custom.id
        )
        try check(customDiag.title == "模型名称不受支持或不存在 (400)", "Custom unsupported model should classify cleanly.")
        try check(customDiag.suggestedModel == nil, "Custom preset must have suggestedModel == nil.")

        let missingModelDiag = AIProviderDiagnostics.diagnose(
            AIClientError.invalidConfiguration("Add a model name"),
            configuration: AIProviderConfiguration(providerKind: .openAICompatible, endpointKind: .chatCompletions, baseURL: "https://gateway.example/v1", model: "")
        )
        let missingModelCopy = missingModelDiag.suggestions.joined(separator: " ")
        try check(missingModelCopy.contains("Sync") && !missingModelCopy.contains("Fetch"), "Invalid configuration copy should reference Sync, not stale Fetch: \(missingModelCopy)")
    }

    private static func openSpeechModelAndVoiceDecoupleGenderFromStyleAndTargetGemini38FlashLite() async throws {
        func readBody(_ request: URLRequest) -> Data {
            if let body = request.httpBody { return body }
            guard let stream = request.httpBodyStream else { return Data() }
            stream.open()
            defer { stream.close() }
            var data = Data()
            let buffer = UnsafeMutablePointer<UInt8>.allocate(capacity: 4096)
            defer { buffer.deallocate() }
            while stream.hasBytesAvailable {
                let read = stream.read(buffer, maxLength: 4096)
                if read > 0 { data.append(buffer, count: read) } else { break }
            }
            return data
        }

        let sessionConfig = URLSessionConfiguration.ephemeral
        sessionConfig.protocolClasses = [StubURLProtocol.self]
        let session = URLSession(configuration: sessionConfig)
        let client = OnlineSpeechSynthesisClient(session: session)
        let samplePCM = Data((0..<240).map { UInt8($0 % 200) })

        func makeGeminiPayload() throws -> Data {
            let obj: [String: Any] = [
                "candidates": [[
                    "content": [
                        "parts": [[
                            "inlineData": [
                                "mimeType": "audio/L16;codec=pcm;rate=24000",
                                "data": samplePCM.base64EncodedString()
                            ]
                        ]]
                    ]
                ]]
            ]
            return try JSONSerialization.data(withJSONObject: obj)
        }

        // 1. Default Gemini targets gemini-3.8-flash-lite-tts + Kore + anti-drift prompt
        StubURLProtocol.handler = { request in
            try check(
                request.url?.absoluteString == "https://generativelanguage.googleapis.com/v1beta/models/gemini-3.8-flash-lite-tts:generateContent",
                "Default Gemini TTS model URL mismatch: \(request.url?.absoluteString ?? "nil")"
            )
            let body = try JSONSerialization.jsonObject(with: readBody(request)) as? [String: Any]
            let contents = body?["contents"] as? [[String: Any]]
            let parts = contents?.first?["parts"] as? [[String: Any]]
            let promptText = parts?.first?["text"] as? String ?? ""
            try check(!promptText.contains("Speak ONLY the quoted text below"), "Gemini prompt must omit old quoted wrapper.")
            let genConfig = body?["generationConfig"] as? [String: Any]
            let speechConfig = genConfig?["speechConfig"] as? [String: Any]
            let voiceConfig = speechConfig?["voiceConfig"] as? [String: Any]
            let prebuilt = voiceConfig?["prebuiltVoiceConfig"] as? [String: Any]
            try check(prebuilt?["voiceName"] as? String == "Kore", "Default Gemini voice must be Kore.")
            let response = HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
            return (response, try makeGeminiPayload())
        }
        _ = try await client.synthesize(
            SpeechSynthesisRequest(text: "Hello world.", engine: .gemini),
            apiKey: "AIza-test"
        )

        // 2. Open string future modelID + locked Charon across all 3 styles
        for style in SpeechStylePreset.allCases {
            StubURLProtocol.handler = { request in
                try check(
                    request.url?.absoluteString == "https://generativelanguage.googleapis.com/v1beta/models/gemini-4-flash-tts:generateContent",
                    "Open string modelID routing mismatch: \(request.url?.absoluteString ?? "nil")"
                )
                let body = try JSONSerialization.jsonObject(with: readBody(request)) as? [String: Any]
                let genConfig = body?["generationConfig"] as? [String: Any]
                let speechConfig = genConfig?["speechConfig"] as? [String: Any]
                let voiceConfig = speechConfig?["voiceConfig"] as? [String: Any]
                let prebuilt = voiceConfig?["prebuiltVoiceConfig"] as? [String: Any]
                try check(prebuilt?["voiceName"] as? String == "Charon", "Style \(style.rawValue) must NEVER flip Charon voice gender!")
                let response = HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
                return (response, try makeGeminiPayload())
            }
            _ = try await client.synthesize(
                SpeechSynthesisRequest(
                    text: "Testing style lock.",
                    engine: .gemini,
                    style: style,
                    modelID: "gemini-4-flash-tts",
                    voiceID: "Charon"
                ),
                apiKey: "AIza-test"
            )
        }

        // 2b. Gemini strips optional leading "models/" prefix and rejects stray path slashes
        StubURLProtocol.handler = { request in
            try check(
                request.url?.absoluteString == "https://generativelanguage.googleapis.com/v1beta/models/gemini-3.8-flash-tts:generateContent",
                "Leading models/ prefix should be stripped cleanly, got \(request.url?.absoluteString ?? "nil")"
            )
            let response = HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
            return (response, try makeGeminiPayload())
        }
        _ = try await client.synthesize(
            SpeechSynthesisRequest(text: "Prefix test.", engine: .gemini, modelID: "models/gemini-3.8-flash-tts", voiceID: "Kore"),
            apiKey: "AIza-test"
        )

        var rejectedSlashedModel = false
        do {
            _ = try await client.synthesize(
                SpeechSynthesisRequest(text: "Slash test.", engine: .gemini, modelID: "../bad/model", voiceID: "Kore"),
                apiKey: "AIza-test"
            )
        } catch SpeechSynthesisError.invalidConfiguration {
            rejectedSlashedModel = true
        }
        try check(rejectedSlashedModel, "Gemini TTS modelID containing extra path slashes must throw invalidConfiguration.")

        // 3. OpenAI tts-1 omits instructions, gpt-4o-mini-tts includes instructions
        let mp3Stub = Data([0x49, 0x44, 0x33, 0x01])
        StubURLProtocol.handler = { request in
            let body = try JSONSerialization.jsonObject(with: readBody(request)) as? [String: Any]
            try check(body?["model"] as? String == "tts-1", "Expected tts-1 model.")
            try check(body?["instructions"] == nil, "tts-1 must omit instructions field.")
            let response = HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
            return (response, mp3Stub)
        }
        _ = try await client.synthesize(
            SpeechSynthesisRequest(text: "Fast check.", engine: .openAI, modelID: "tts-1", voiceID: "onyx"),
            apiKey: "sk-test"
        )

        StubURLProtocol.handler = { request in
            let body = try JSONSerialization.jsonObject(with: readBody(request)) as? [String: Any]
            try check(body?["model"] as? String == "gpt-4o-mini-tts", "Expected gpt-4o-mini-tts model.")
            try check((body?["instructions"] as? String)?.isEmpty == false, "gpt-4o-mini-tts must include instructions.")
            let response = HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
            return (response, mp3Stub)
        }
        _ = try await client.synthesize(
            SpeechSynthesisRequest(text: "Quality check.", engine: .openAI, modelID: "gpt-4o-mini-tts", voiceID: "coral"),
            apiKey: "sk-test"
        )
    }

    @MainActor
    private static func readerPreferencesOpenSpeechFieldsDecodeLegacyJSONAndPreserveTypographyReset() throws {
        let defaultsSuiteName = "NativeSpeakerCoreChecks-R88Prefs-\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: defaultsSuiteName)!
        defer { defaults.removePersistentDomain(forName: defaultsSuiteName) }

        // 1. Legacy R86/R87 JSON missing R88 open speech model/voice fields
        let legacyJSON = """
        {
          "fontFamily": "sans",
          "fontSize": 16,
          "lineSpacing": "comfortable",
          "contentWidth": "comfortable",
          "paperTone": "system",
          "speechAccent": "us",
          "speechRate": "normal",
          "speechEngine": "gemini",
          "speechStyle": "warmNarrative"
        }
        """.data(using: .utf8)!
        defaults.set(legacyJSON, forKey: "NativeSpeakerReader.readerPreferences")

        let store = ReadingStateStore(defaults: defaults)
        let decoded = store.loadReaderPreferences()
        try check(decoded.geminiSpeechModelID == "gemini-3.8-flash-lite-tts", "Default geminiSpeechModelID mismatch.")
        try check(decoded.openAISpeechModelID == "gpt-4o-mini-tts", "Default openAISpeechModelID mismatch.")
        try check(decoded.geminiVoiceID == "Kore", "Default geminiVoiceID mismatch.")
        try check(decoded.openAIVoiceID == "coral", "Default openAIVoiceID mismatch.")
        try check(decoded.xaiVoiceID == "ara", "Default xaiVoiceID mismatch.")

        // 2. Round-trip arbitrary future model IDs & typography isolation
        var futurePrefs = decoded
        futurePrefs.geminiSpeechModelID = "gemini-4-flash-tts"
        futurePrefs.openAISpeechModelID = "gpt-5-tts"
        futurePrefs.geminiVoiceID = "Charon"
        futurePrefs.openAIVoiceID = "onyx"
        futurePrefs.xaiVoiceID = "rex"
        try check(!futurePrefs.hasCustomTypography, "Speech model/voice edits must NOT set hasCustomTypography.")

        store.saveReaderPreferences(futurePrefs)
        let reloaded = store.loadReaderPreferences()
        try check(reloaded.geminiSpeechModelID == "gemini-4-flash-tts", "Future geminiSpeechModelID did not round-trip.")
        try check(reloaded.openAISpeechModelID == "gpt-5-tts", "Future openAISpeechModelID did not round-trip.")
        try check(reloaded.geminiVoiceID == "Charon", "geminiVoiceID did not round-trip.")
        try check(reloaded.openAIVoiceID == "onyx", "openAIVoiceID did not round-trip.")
        try check(reloaded.xaiVoiceID == "rex", "xaiVoiceID did not round-trip.")

        // 3. resetTypographyDefaults preserves all R88 speech fields
        var mixed = reloaded
        mixed.fontFamily = .serif
        mixed.fontSize = 21
        try check(mixed.hasCustomTypography, "Edited font should mark hasCustomTypography.")
        mixed.resetTypographyDefaults()
        try check(!mixed.hasCustomTypography, "resetTypographyDefaults should clear typography edits.")
        try check(mixed.geminiSpeechModelID == "gemini-4-flash-tts", "resetTypographyDefaults must preserve geminiSpeechModelID.")
        try check(mixed.openAISpeechModelID == "gpt-5-tts", "resetTypographyDefaults must preserve openAISpeechModelID.")
        try check(mixed.geminiVoiceID == "Charon", "resetTypographyDefaults must preserve geminiVoiceID.")
        try check(mixed.openAIVoiceID == "onyx", "resetTypographyDefaults must preserve openAIVoiceID.")
        try check(mixed.xaiVoiceID == "rex", "resetTypographyDefaults must preserve xaiVoiceID.")

        // 4. Verify Library.json stays 8-field untouched
        let root = try makeTemporaryRoot()
        defer { try? FileManager.default.removeItem(at: root) }
        let repository = LocalReadingRepository(fileStore: FileStore(rootDirectory: root))
        let docSourceURL = root.appending(path: "schema-guard.txt")
        try "Hello world.".write(to: docSourceURL, atomically: true, encoding: .utf8)
        _ = try repository.addImportedDocument(title: "Schema Guard", kind: .text, text: "Hello world.", originalURL: docSourceURL)
        let libraryData = try Data(contentsOf: root.appending(path: "Library.json"))
        let jsonObject = try JSONSerialization.jsonObject(with: libraryData) as? [String: Any]
        let docsArray = jsonObject?["documents"] as? [[String: Any]]
        let docKeys = Set(docsArray?.first?.keys.map { $0 } ?? [])
        let expectedDocKeys: Set<String> = ["id", "title", "kindRawValue", "fileName", "textContent", "createdAt", "updatedAt", "readingProgress"]
        try check(docKeys == expectedDocKeys, "Library.json ReadingDocument 8-field schema must stay untouched: \(docKeys)")
    }

    private static func workspaceLayoutCalculatorHandlesAllVisibilityModesAndHalfScreen720WithoutOverflow() throws {
        let profiles: [(name: String, constraints: WorkspaceColumnConstraints, proportions: WorkspaceColumnProportions)] = [
            (
                "readingFocus",
                WorkspaceColumnConstraints(
                    sidebar: WorkspaceColumnBounds(min: 145, ideal: 170, max: 200),
                    reader: WorkspaceColumnBounds(min: 760, ideal: 1120, max: 1800),
                    inspector: WorkspaceColumnBounds(min: 260, ideal: 310, max: 360)
                ),
                WorkspaceColumnProportions(sidebar: 0.12, reader: 0.68, inspector: 0.20)
            ),
            (
                "balanced",
                WorkspaceColumnConstraints(
                    sidebar: WorkspaceColumnBounds(min: 170, ideal: 210, max: 260),
                    reader: WorkspaceColumnBounds(min: 520, ideal: 760, max: 1320),
                    inspector: WorkspaceColumnBounds(min: 340, ideal: 430, max: 520)
                ),
                WorkspaceColumnProportions(sidebar: 0.15, reader: 0.55, inspector: 0.30)
            ),
            (
                "reviewMode",
                WorkspaceColumnConstraints(
                    sidebar: WorkspaceColumnBounds(min: 200, ideal: 250, max: 320),
                    reader: WorkspaceColumnBounds(min: 420, ideal: 560, max: 900),
                    inspector: WorkspaceColumnBounds(min: 520, ideal: 640, max: 780)
                ),
                WorkspaceColumnProportions(sidebar: 0.16, reader: 0.42, inspector: 0.42)
            ),
            (
                "compact",
                WorkspaceColumnConstraints(
                    sidebar: WorkspaceColumnBounds(min: 135, ideal: 155, max: 180),
                    reader: WorkspaceColumnBounds(min: 360, ideal: 500, max: 760),
                    inspector: WorkspaceColumnBounds(min: 260, ideal: 300, max: 340)
                ),
                WorkspaceColumnProportions(sidebar: 0.12, reader: 0.58, inspector: 0.30)
            ),
            (
                "custom",
                WorkspaceColumnConstraints(
                    sidebar: WorkspaceColumnBounds(min: 120, ideal: 180, max: 360),
                    reader: WorkspaceColumnBounds(min: 360, ideal: 760, max: 2_400),
                    inspector: WorkspaceColumnBounds(min: 240, ideal: 420, max: 860)
                ),
                WorkspaceColumnProportions(sidebar: 0.15, reader: 0.55, inspector: 0.30)
            )
        ]

        let visibilities: [WorkspacePanelVisibility] = [
            WorkspacePanelVisibility(isLibraryVisible: true, isExplainVisible: true),
            WorkspacePanelVisibility(isLibraryVisible: false, isExplainVisible: true),
            WorkspacePanelVisibility(isLibraryVisible: true, isExplainVisible: false),
            WorkspacePanelVisibility(isLibraryVisible: false, isExplainVisible: false)
        ]
        let widthsToCheck: [CGFloat] = [600, 720, 980, 1320, 1800]

        for profile in profiles {
            for visibility in visibilities {
                for totalWidth in widthsToCheck {
                    let widths = WorkspaceLayoutCalculator.widths(
                        totalWidth: totalWidth,
                        proportions: profile.proportions,
                        constraints: profile.constraints,
                        visibility: visibility
                    )
                    let dividerSpace = CGFloat(visibility.activeDividerCount) * WorkspaceLayoutCalculator.dividerWidth
                    let sum = widths.sidebar + widths.reader + widths.inspector + dividerSpace
                    try check(
                        sum == totalWidth.rounded(.down),
                        "Width sum mismatch for \(profile.name) vis=\(visibility) total=\(totalWidth): got \(sum) (\(widths))."
                    )
                    try check(
                        widths.sidebar >= 0 && widths.reader >= 0 && widths.inspector >= 0,
                        "Negative width for \(profile.name) vis=\(visibility) total=\(totalWidth): \(widths)."
                    )
                    if !visibility.isLibraryVisible {
                        try check(widths.sidebar == 0, "Collapsed Library must be 0pt.")
                    }
                    if !visibility.isExplainVisible {
                        try check(widths.inspector == 0, "Collapsed Explain must be 0pt.")
                    }
                    if visibility.isPureReader {
                        try check(visibility.activeDividerCount == 0, "Pure Reader must have 0 active dividers.")
                        try check(widths.reader == totalWidth.rounded(.down), "Pure Reader must fill full width.")
                    }
                }
            }
        }

        // Collapsing Library at 1320pt Balanced transfers freed width to Reader while keeping Explain steady.
        let balanced = profiles[1]
        let threeCol = WorkspaceLayoutCalculator.widths(
            totalWidth: 1320,
            proportions: balanced.proportions,
            constraints: balanced.constraints,
            visibility: WorkspacePanelVisibility(isLibraryVisible: true, isExplainVisible: true)
        )
        let readerExplain = WorkspaceLayoutCalculator.widths(
            totalWidth: 1320,
            proportions: balanced.proportions,
            constraints: balanced.constraints,
            visibility: WorkspacePanelVisibility(isLibraryVisible: false, isExplainVisible: true)
        )
        let readerGain = readerExplain.reader - threeCol.reader
        let inspectorDrift = abs(readerExplain.inspector - threeCol.inspector)
        try check(
            readerGain >= 190 && readerGain <= 210,
            "Collapsing Library at 1320pt Balanced should give Reader ~195-205pt, got \(readerGain)pt."
        )
        try check(
            inspectorDrift <= 5,
            "Collapsing Library at 1320pt Balanced must keep Explain steady (±5pt), drifted by \(inspectorDrift)pt."
        )
    }

    private static func workspaceLayoutCalculator2ColumnDragPreservesHiddenColumnProportion() throws {
        let constraints = WorkspaceColumnConstraints(
            sidebar: WorkspaceColumnBounds(min: 170, ideal: 210, max: 260),
            reader: WorkspaceColumnBounds(min: 520, ideal: 760, max: 1320),
            inspector: WorkspaceColumnBounds(min: 340, ideal: 430, max: 520)
        )
        let base = WorkspaceColumnProportions(sidebar: 0.15, reader: 0.55, inspector: 0.30)

        // 1. Reader + Explain (hidden Library)
        let reVisibility = WorkspacePanelVisibility(isLibraryVisible: false, isExplainVisible: true)
        let reStart = WorkspaceLayoutCalculator.widths(
            totalWidth: 1320,
            proportions: base,
            constraints: constraints,
            visibility: reVisibility
        )
        let reDragged = WorkspaceLayoutCalculator.adjustedProportions(
            startWidths: reStart,
            baseProportions: base,
            sidebarDelta: 0,
            inspectorDelta: 60,
            totalWidth: 1320,
            constraints: constraints,
            visibility: reVisibility
        )
        let reSum = reDragged.sidebar + reDragged.reader + reDragged.inspector
        try check(abs(reDragged.sidebar - 0.15) <= 0.01, "2-col drag must preserve hidden sidebar proportion (got \(reDragged.sidebar)).")
        try check(abs(reSum - 1.0) <= 0.001, "2-col dragged proportions must sum to 1.0 (got \(reSum)).")
        let reRoundTrip = WorkspaceLayoutCalculator.widths(
            totalWidth: 1320,
            proportions: reDragged,
            constraints: constraints,
            visibility: reVisibility
        )
        let expectedInspector = min(constraints.inspector.max, reStart.inspector + 60)
        try check(
            abs(reRoundTrip.inspector - expectedInspector) <= 2,
            "2-col drag round-trip Explain width mismatch: expected \(expectedInspector), got \(reRoundTrip.inspector)."
        )

        // 2. Library + Reader (hidden Explain)
        let lrVisibility = WorkspacePanelVisibility(isLibraryVisible: true, isExplainVisible: false)
        let lrStart = WorkspaceLayoutCalculator.widths(
            totalWidth: 1320,
            proportions: base,
            constraints: constraints,
            visibility: lrVisibility
        )
        let lrDragged = WorkspaceLayoutCalculator.adjustedProportions(
            startWidths: lrStart,
            baseProportions: base,
            sidebarDelta: 40,
            inspectorDelta: 0,
            totalWidth: 1320,
            constraints: constraints,
            visibility: lrVisibility
        )
        let lrSum = lrDragged.sidebar + lrDragged.reader + lrDragged.inspector
        try check(abs(lrDragged.inspector - 0.30) <= 0.01, "2-col drag must preserve hidden inspector proportion (got \(lrDragged.inspector)).")
        try check(abs(lrSum - 1.0) <= 0.001, "Symmetric 2-col dragged proportions must sum to 1.0 (got \(lrSum)).")
        let lrRoundTrip = WorkspaceLayoutCalculator.widths(
            totalWidth: 1320,
            proportions: lrDragged,
            constraints: constraints,
            visibility: lrVisibility
        )
        let expectedSidebar = min(constraints.sidebar.max, lrStart.sidebar + 40)
        try check(
            abs(lrRoundTrip.sidebar - expectedSidebar) <= 2,
            "2-col drag round-trip Library width mismatch: expected \(expectedSidebar), got \(lrRoundTrip.sidebar)."
        )
    }

    private static func geminiTTSRequestUsesVerbatimTextAndStructuredSpeechMetadata() async throws {
        func readBody(_ request: URLRequest) -> Data {
            if let body = request.httpBody { return body }
            guard let stream = request.httpBodyStream else { return Data() }
            stream.open()
            defer { stream.close() }
            var data = Data()
            let buffer = UnsafeMutablePointer<UInt8>.allocate(capacity: 4096)
            defer { buffer.deallocate() }
            while stream.hasBytesAvailable {
                let read = stream.read(buffer, maxLength: 4096)
                if read > 0 { data.append(buffer, count: read) } else { break }
            }
            return data
        }

        let sessionConfig = URLSessionConfiguration.ephemeral
        sessionConfig.protocolClasses = [StubURLProtocol.self]
        let session = URLSession(configuration: sessionConfig)
        let client = OnlineSpeechSynthesisClient(session: session)
        let sampleText = "Ohhhh, I didn't realize you meant that!"
        let samplePCM = Data((0..<240).map { UInt8($0 % 200) })

        StubURLProtocol.handler = { request in
            let body = try JSONSerialization.jsonObject(with: readBody(request)) as? [String: Any]
            let contents = body?["contents"] as? [[String: Any]]
            let parts = contents?.first?["parts"] as? [[String: Any]]
            let text = parts?.first?["text"] as? String ?? ""
            try check(text == sampleText, "Gemini parts[0].text must be strictly verbatim user text, got: \(text)")
            try check(!text.contains("Read aloud") && !text.contains("accent") && !text.contains("tone"), "Gemini text must not include prompt prefix.")

            let metadata = parts?.first?["speechMetadata"] as? [String: Any]
            let style = metadata?["style"] as? String ?? ""
            try check(style.contains("UK English accent"), "speechMetadata.style missing accent: \(style)")
            try check(style.contains("storyteller"), "speechMetadata.style missing warmNarrative guidance: \(style)")
            try check(style.contains("gentle irony"), "speechMetadata.style missing emotionHint: \(style)")

            let responsePayload: [String: Any] = [
                "candidates": [[
                    "content": [
                        "parts": [[
                            "inlineData": [
                                "mimeType": "audio/L16;codec=pcm;rate=24000",
                                "data": samplePCM.base64EncodedString()
                            ]
                        ]]
                    ]
                ]]
            ]
            let data = try JSONSerialization.data(withJSONObject: responsePayload)
            let response = HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
            return (response, data)
        }

        let clip = try await client.synthesize(
            SpeechSynthesisRequest(
                text: sampleText,
                engine: .gemini,
                style: .warmNarrative,
                accent: .uk,
                rate: .normal,
                emotionHint: "gentle irony",
                modelID: "gemini-3.8-flash-lite-tts",
                voiceID: "Kore"
            ),
            apiKey: "AIza-test"
        )
        try check(clip.fileExtension == "wav" && !clip.data.isEmpty, "Gemini verbatim TTS request should succeed with WAV clip.")
    }

    private static func geminiTTSOmitsSpeechMetadataForLegacy25AndRetriesOn400SchemaRejection() async throws {
        func readBody(_ request: URLRequest) -> Data {
            if let body = request.httpBody { return body }
            guard let stream = request.httpBodyStream else { return Data() }
            stream.open()
            defer { stream.close() }
            var data = Data()
            let buffer = UnsafeMutablePointer<UInt8>.allocate(capacity: 4096)
            defer { buffer.deallocate() }
            while stream.hasBytesAvailable {
                let read = stream.read(buffer, maxLength: 4096)
                if read > 0 { data.append(buffer, count: read) } else { break }
            }
            return data
        }

        let sessionConfig = URLSessionConfiguration.ephemeral
        sessionConfig.protocolClasses = [StubURLProtocol.self]
        let session = URLSession(configuration: sessionConfig)
        let client = OnlineSpeechSynthesisClient(session: session)
        let samplePCM = Data((0..<120).map { UInt8($0 % 200) })

        func makeSuccessData() throws -> Data {
            let obj: [String: Any] = [
                "candidates": [[
                    "content": [
                        "parts": [[
                            "inlineData": [
                                "mimeType": "audio/L16;codec=pcm;rate=24000",
                                "data": samplePCM.base64EncodedString()
                            ]
                        ]]
                    ]
                ]]
            ]
            return try JSONSerialization.data(withJSONObject: obj)
        }

        final class RequestCounter: @unchecked Sendable {
            private let lock = NSLock()
            var count = 0
            var partsList: [[String: Any]] = []
            func record(part: [String: Any]?) -> Int {
                lock.withLock {
                    count += 1
                    if let part { partsList.append(part) }
                    return count
                }
            }
        }

        // Part A: Legacy 2.5 omits speechMetadata upfront in a single request
        let counterA = RequestCounter()
        StubURLProtocol.handler = { request in
            let body = try JSONSerialization.jsonObject(with: readBody(request)) as? [String: Any]
            let part = ((body?["contents"] as? [[String: Any]])?.first?["parts"] as? [[String: Any]])?.first
            _ = counterA.record(part: part)
            let response = HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
            return (response, try makeSuccessData())
        }
        _ = try await client.synthesize(
            SpeechSynthesisRequest(
                text: "Legacy model check.",
                engine: .gemini,
                modelID: "gemini-2.5-flash-preview-tts",
                voiceID: "Kore"
            ),
            apiKey: "AIza-test"
        )
        try check(counterA.count == 1, "Legacy 2.5 should make exactly 1 request, got \(counterA.count).")
        try check(counterA.partsList.first?["text"] as? String == "Legacy model check.", "Legacy 2.5 text must be verbatim.")
        try check(counterA.partsList.first?["speechMetadata"] == nil, "Legacy 2.5 must omit speechMetadata.")

        // Part B: 3.8 retries once without speechMetadata on HTTP 400 schema rejection
        let counterB = RequestCounter()
        StubURLProtocol.handler = { request in
            let body = try JSONSerialization.jsonObject(with: readBody(request)) as? [String: Any]
            let part = ((body?["contents"] as? [[String: Any]])?.first?["parts"] as? [[String: Any]])?.first
            let n = counterB.record(part: part)
            if n == 1 {
                let errBody = #"{"error":{"message":"Invalid JSON payload received. Unknown name \"speechMetadata\" at 'contents[0].parts[0]'"}}"#
                let response = HTTPURLResponse(url: request.url!, statusCode: 400, httpVersion: nil, headerFields: nil)!
                return (response, Data(errBody.utf8))
            }
            let response = HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
            return (response, try makeSuccessData())
        }
        let retriedClip = try await client.synthesize(
            SpeechSynthesisRequest(
                text: "Retry cleanly.",
                engine: .gemini,
                modelID: "gemini-3.8-flash-lite-tts",
                voiceID: "Kore"
            ),
            apiKey: "AIza-test"
        )
        try check(counterB.count == 2, "Schema rejection 400 should retry once (2 total requests), got \(counterB.count).")
        try check(counterB.partsList[0]["speechMetadata"] != nil, "Request #1 should include speechMetadata.")
        try check(counterB.partsList[1]["speechMetadata"] == nil, "Request #2 fallback must omit speechMetadata.")
        try check(counterB.partsList[1]["text"] as? String == "Retry cleanly.", "Request #2 fallback must keep verbatim text.")
        try check(retriedClip.fileExtension == "wav", "Retried synthesis should succeed.")

        // Part C: Non-schema HTTP 400 must NOT retry
        let counterC = RequestCounter()
        StubURLProtocol.handler = { request in
            let body = try JSONSerialization.jsonObject(with: readBody(request)) as? [String: Any]
            let part = ((body?["contents"] as? [[String: Any]])?.first?["parts"] as? [[String: Any]])?.first
            _ = counterC.record(part: part)
            let errBody = #"{"error":{"message":"API key not valid. Please pass a valid API key."}}"#
            let response = HTTPURLResponse(url: request.url!, statusCode: 400, httpVersion: nil, headerFields: nil)!
            return (response, Data(errBody.utf8))
        }
        var caughtNonSchema400 = false
        do {
            _ = try await client.synthesize(
                SpeechSynthesisRequest(
                    text: "Should not retry.",
                    engine: .gemini,
                    modelID: "gemini-3.8-flash-lite-tts",
                    voiceID: "Kore"
                ),
                apiKey: "AIza-bad"
            )
        } catch SpeechSynthesisError.requestFailed(400, _) {
            caughtNonSchema400 = true
        }
        try check(caughtNonSchema400, "Non-schema 400 should throw requestFailed(400, ...).")
        try check(counterC.count == 1, "Non-schema 400 must NOT retry, got \(counterC.count) requests.")
    }

    private static func speechAudioCacheInvalidatesLegacyGeminiKeyWhilePreservingOtherEngines() throws {
        func legacyHash(
            engineRaw: String,
            style: SpeechStylePreset,
            accent: SpeechAccent,
            rate: SpeechRatePreset,
            model: String,
            voice: String,
            text: String,
            emotionHint: String?
        ) -> String {
            let components = [engineRaw, style.rawValue, accent.rawValue, rate.rawValue, model, voice, text, emotionHint ?? ""]
            let canonical = components.map { "\($0.utf8.count):\($0)" }.joined(separator: "|")
            return SHA256.hash(data: Data(canonical.utf8)).map { String(format: "%02x", $0) }.joined()
        }

        let geminiKey = SpeechAudioCache.cacheKey(
            engine: .gemini,
            style: .warmNarrative,
            accent: .uk,
            rate: .normal,
            model: "gemini-3.8-flash-lite-tts",
            voice: "Kore",
            text: "Hello world.",
            emotionHint: "calm"
        )
        let legacyGeminiKey = legacyHash(
            engineRaw: SpeechEngineKind.gemini.rawValue,
            style: .warmNarrative,
            accent: .uk,
            rate: .normal,
            model: "gemini-3.8-flash-lite-tts",
            voice: "Kore",
            text: "Hello world.",
            emotionHint: "calm"
        )
        try check(geminiKey.count == 64, "Gemini cache key must be 64-char SHA-256 hex string.")
        try check(geminiKey != legacyGeminiKey, "Gemini cache key must differ from legacy unversioned gemini hash.")
        try check(SpeechAudioCache.geminiCacheNamespace == "gemini-v2", "Expected geminiCacheNamespace == gemini-v2.")

        let openAIKey = SpeechAudioCache.cacheKey(
            engine: .openAI,
            style: .conversational,
            accent: .us,
            rate: .normal,
            model: "gpt-4o-mini-tts",
            voice: "coral",
            text: "Hello world.",
            emotionHint: nil
        )
        let legacyOpenAIKey = legacyHash(
            engineRaw: SpeechEngineKind.openAI.rawValue,
            style: .conversational,
            accent: .us,
            rate: .normal,
            model: "gpt-4o-mini-tts",
            voice: "coral",
            text: "Hello world.",
            emotionHint: nil
        )
        try check(openAIKey == legacyOpenAIKey, "OpenAI cache key must stay identical to pre-R90 format.")

        let xaiKey = SpeechAudioCache.cacheKey(
            engine: .xaiGrok,
            style: .conversational,
            accent: .uk,
            rate: .slow,
            model: "xai-tts",
            voice: "ara",
            text: "Hello world.",
            emotionHint: nil
        )
        let legacyXAIKey = legacyHash(
            engineRaw: SpeechEngineKind.xaiGrok.rawValue,
            style: .conversational,
            accent: .uk,
            rate: .slow,
            model: "xai-tts",
            voice: "ara",
            text: "Hello world.",
            emotionHint: nil
        )
        try check(xaiKey == legacyXAIKey, "xAI Grok cache key must stay identical to pre-R90 format.")
    }

    // MARK: - R91 TDD Checks

    private static func apiKeyVaultColdStartAndSettingsCheckTriggerZeroDecryptReads() throws {
        let root = try makeTemporaryRoot()
        defer { try? FileManager.default.removeItem(at: root) }
        let fileStore = FileStore(rootDirectory: root)
        let keychain = InMemoryKeychainStore()

        try keychain.save("sk-deepseek-secret", account: NativeSpeakerKeychainAccount.apiKeyAccount(forPresetID: "deepseek"))
        try keychain.save("AIza-gemini-secret", account: NativeSpeakerKeychainAccount.apiKeyAccount(forPresetID: "gemini"))
        try keychain.save("xai-tok-987654", account: NativeSpeakerKeychainAccount.speechAPIKeyAccount(forEngineID: SpeechEngineKind.xaiGrok.rawValue))

        let vaultStore = APIKeyVaultStore(
            secretStore: keychain,
            fileStore: fileStore,
            cacheInMemory: true
        )
        let index = vaultStore.bootstrapIndexWithoutPrompting(activePresetID: "deepseek")

        try check(keychain.decryptReadCallCount == 0, "Cold start bootstrap must trigger 0 decrypt reads, got \(keychain.decryptReadCallCount).")
        try check(keychain.attributeProbeCallCount > 0, "Cold start bootstrap should probe item attributes without decrypting.")
        try check(index.configuredProviderPresetIDs == ["deepseek", "gemini"], "Unexpected configured provider IDs: \(index.configuredProviderPresetIDs)")
        try check(index.configuredSpeechEngineIDs == [SpeechEngineKind.xaiGrok.rawValue], "Unexpected configured speech engine IDs: \(index.configuredSpeechEngineIDs)")
        try check(!index.legacyMigrationCompleted, "Legacy scattered items should keep legacyMigrationCompleted = false until unlocked.")

        let indexURL = root.appending(path: ConfiguredAPIKeysIndex.fileName)
        let rawIndex = try String(contentsOf: indexURL, encoding: .utf8)
        for forbidden in ["sk-", "AIza", "xai-tok-", "sk-deepseek-secret", "AIza-gemini-secret", "xai-tok-987654"] {
            try check(!rawIndex.contains(forbidden), "ConfiguredAPIKeysIndex.json must never contain secret substring '\(forbidden)'.")
        }
    }

    private static func apiKeyVaultMigratesLegacyScatteredKeysOnceAndCachesInMemory() throws {
        let root = try makeTemporaryRoot()
        defer { try? FileManager.default.removeItem(at: root) }
        let fileStore = FileStore(rootDirectory: root)
        let keychain = InMemoryKeychainStore()

        try keychain.save("sk-legacy-kimi", account: NativeSpeakerKeychainAccount.openAIAPIKey)
        try keychain.save("sk-deepseek-legacy", account: NativeSpeakerKeychainAccount.apiKeyAccount(forPresetID: "deepseek"))
        try keychain.save("AIza-gemini-legacy", account: NativeSpeakerKeychainAccount.apiKeyAccount(forPresetID: "gemini"))
        try keychain.save("sk-openai-speech-legacy", account: NativeSpeakerKeychainAccount.speechAPIKeyAccount(forEngineID: SpeechEngineKind.openAI.rawValue))

        let vaultStore = APIKeyVaultStore(
            secretStore: keychain,
            fileStore: fileStore,
            cacheInMemory: true
        )
        let providerStore = ProviderAPIKeyStore(vaultStore: vaultStore)
        let speechStore = SpeechAPIKeyStore(vaultStore: vaultStore)

        let deepSeekKey = try providerStore.readKey(forPresetID: "deepseek", activePresetID: "kimi-moonshot")
        let hasVault = try keychain.containsItem(account: NativeSpeakerKeychainAccount.consolidatedVaultV1)
        let hasLegacyOpenAI = try keychain.containsItem(account: NativeSpeakerKeychainAccount.openAIAPIKey)
        let hasLegacyDeepSeek = try keychain.containsItem(account: NativeSpeakerKeychainAccount.apiKeyAccount(forPresetID: "deepseek"))
        let hasLegacyGemini = try keychain.containsItem(account: NativeSpeakerKeychainAccount.apiKeyAccount(forPresetID: "gemini"))
        let hasLegacySpeechOpenAI = try keychain.containsItem(account: NativeSpeakerKeychainAccount.speechAPIKeyAccount(forEngineID: SpeechEngineKind.openAI.rawValue))
        try check(deepSeekKey == "sk-deepseek-legacy", "Expected DeepSeek key after consolidation, got \(String(describing: deepSeekKey)).")
        try check(hasVault, "Consolidated vault item must exist after migration.")
        try check(!hasLegacyOpenAI, "Legacy openai-api-key must be deleted after migration.")
        try check(!hasLegacyDeepSeek, "Legacy DeepSeek key must be deleted after migration.")
        try check(!hasLegacyGemini, "Legacy Gemini key must be deleted after migration.")
        try check(!hasLegacySpeechOpenAI, "Legacy OpenAI speech key must be deleted after migration.")

        let indexURL = root.appending(path: ConfiguredAPIKeysIndex.fileName)
        let persistedIndex = try JSONDecoder().decode(ConfiguredAPIKeysIndex.self, from: Data(contentsOf: indexURL))
        try check(persistedIndex.legacyMigrationCompleted, "Persisted index must mark legacyMigrationCompleted = true after migration.")

        let readsAfterMigration = keychain.decryptReadCallCount
        let kimiKey = try providerStore.readKey(forPresetID: "kimi-moonshot")
        let geminiKey = try providerStore.readKey(forPresetID: "gemini")
        let openAISpeechKey = try speechStore.readDedicatedKey(for: .openAI)
        try check(kimiKey == "sk-legacy-kimi", "Migrated legacy openai-api-key should map to active preset kimi-moonshot.")
        try check(geminiKey == "AIza-gemini-legacy", "Migrated Gemini key should be readable from memory cache.")
        try check(openAISpeechKey == "sk-openai-speech-legacy", "Migrated OpenAI speech key should be readable from memory cache.")
        try check(keychain.decryptReadCallCount == readsAfterMigration, "Subsequent reads within session must use in-memory cache with 0 extra decrypt reads.")
    }

    private static func apiKeyVaultPreservesBadgesAndUnreadLegacyKeysWhenAccessDenied() throws {
        let root = try makeTemporaryRoot()
        defer { try? FileManager.default.removeItem(at: root) }
        let fileStore = FileStore(rootDirectory: root)
        let keychain = InMemoryKeychainStore()

        let deepSeekAccount = NativeSpeakerKeychainAccount.apiKeyAccount(forPresetID: "deepseek")
        let geminiAccount = NativeSpeakerKeychainAccount.apiKeyAccount(forPresetID: "gemini")
        try keychain.save("sk-deepseek-keep", account: deepSeekAccount)
        try keychain.save("AIza-gemini-keep", account: geminiAccount)

        let vaultStore = APIKeyVaultStore(
            secretStore: keychain,
            fileStore: fileStore,
            cacheInMemory: true
        )
        let initialIndex = vaultStore.bootstrapIndexWithoutPrompting(activePresetID: "deepseek")
        try check(initialIndex.configuredProviderPresetIDs == ["deepseek", "gemini"], "Initial bootstrap should detect both legacy keys.")

        keychain.simulateAccessDenied = true
        var threwAccessDenied = false
        do {
            _ = try vaultStore.readProviderKey(forPresetID: "deepseek", activePresetID: "deepseek")
        } catch {
            threwAccessDenied = KeychainError.isAccessDenied(error)
        }

        try check(threwAccessDenied, "Denied Keychain read must throw KeychainError with isAccessDenied == true.")
        try check(vaultStore.isAccessDenied, "vaultStore.isAccessDenied must be true after access denial.")
        let indexAfterDeny = vaultStore.bootstrapIndexWithoutPrompting(activePresetID: "deepseek")
        let deepSeekExistsAfterDeny = try keychain.containsItem(account: deepSeekAccount)
        let geminiExistsAfterDeny = try keychain.containsItem(account: geminiAccount)
        try check(indexAfterDeny.configuredProviderPresetIDs == ["deepseek", "gemini"], "Denial must preserve saved provider badges.")
        try check(deepSeekExistsAfterDeny, "Unread legacy DeepSeek key must remain intact after denial.")
        try check(geminiExistsAfterDeny, "Unread legacy Gemini key must remain intact after denial.")

        keychain.simulateAccessDenied = false
        let recoveredKey = try vaultStore.readProviderKey(forPresetID: "deepseek", activePresetID: "deepseek")
        let deepSeekExistsAfterRecovery = try keychain.containsItem(account: deepSeekAccount)
        let geminiExistsAfterRecovery = try keychain.containsItem(account: geminiAccount)
        try check(recoveredKey == "sk-deepseek-keep", "Retrying after authorization must return the saved DeepSeek key.")
        try check(!vaultStore.isAccessDenied, "vaultStore.isAccessDenied must clear after successful unlock.")
        try check(!deepSeekExistsAfterRecovery, "Legacy DeepSeek key should be cleaned up after successful migration.")
        try check(!geminiExistsAfterRecovery, "Legacy Gemini key should be cleaned up after successful migration.")
    }

    private static func apiKeyVaultNeverOverwritesExistingLockedVaultOnSaveOrDelete() throws {
        let root = try makeTemporaryRoot()
        defer { try? FileManager.default.removeItem(at: root) }
        let fileStore = FileStore(rootDirectory: root)
        let keychain = InMemoryKeychainStore()

        let initialVault = APIKeyVaultStore(
            secretStore: keychain,
            fileStore: fileStore,
            cacheInMemory: true
        )
        try initialVault.saveProviderKey("sk-deepseek-1", forPresetID: "deepseek", activePresetID: "deepseek")
        try initialVault.saveProviderKey("AIza-gemini-2", forPresetID: "gemini", activePresetID: "deepseek")

        // Simulate a fresh app launch before unlock with Keychain access denied
        let lockedVault = APIKeyVaultStore(
            secretStore: keychain,
            fileStore: fileStore,
            cacheInMemory: true
        )
        keychain.simulateAccessDenied = true

        var saveDenied = false
        do {
            try lockedVault.saveProviderKey("sk-openai-3", forPresetID: "openai", activePresetID: "deepseek")
        } catch {
            saveDenied = KeychainError.isAccessDenied(error)
        }
        try check(saveDenied, "Saving into a locked vault must throw KeychainError.isAccessDenied instead of overwriting.")

        var deleteDenied = false
        do {
            try lockedVault.deleteProviderKey(forPresetID: "deepseek", activePresetID: "deepseek")
        } catch {
            deleteDenied = KeychainError.isAccessDenied(error)
        }
        try check(deleteDenied, "Deleting from a locked vault must throw KeychainError.isAccessDenied instead of overwriting.")

        keychain.simulateAccessDenied = false
        let deepSeekAfter = try lockedVault.readProviderKey(forPresetID: "deepseek")
        let geminiAfter = try lockedVault.readProviderKey(forPresetID: "gemini")
        let openAIAfter = try lockedVault.readProviderKey(forPresetID: "openai")
        try check(deepSeekAfter == "sk-deepseek-1", "Existing DeepSeek key must remain intact after blocked save/delete.")
        try check(geminiAfter == "AIza-gemini-2", "Existing Gemini key must remain intact after blocked save/delete.")
        try check(openAIAfter == nil, "Blocked save must not have written OpenAI key.")
    }

    private static func aiProviderDiagnosticsClassifiesKeychainDeniedClearlyInPlainChinese() throws {
        let config = AIProviderPreset.deepSeek.configuration
        for status in [errSecAuthFailed, errSecUserCanceled] {
            let diagnostic = AIProviderDiagnostics.diagnose(
                KeychainError.unexpectedStatus(status),
                configuration: config,
                presetID: AIProviderPreset.deepSeek.id
            )
            try check(diagnostic.title.contains("钥匙串") && diagnostic.title.contains("未授权"), "Unexpected diagnostic title for \(status): \(diagnostic.title)")
            try check(diagnostic.summary.contains("未丢失"), "Diagnostic summary must reassure user that keys were not lost: \(diagnostic.summary)")
            try check(diagnostic.suggestions.contains(where: { $0.contains("始终允许") }), "Diagnostic suggestions must mention 始终允许: \(diagnostic.suggestions)")
        }
    }

    private static func localCodeSigningServiceDetectsIdentityPriorityAndResignContract() async throws {
        let developerIDOutput = """
          1) AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA "Apple Development: Test User (ABCDE12345)"
          2) BBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBB "MurMur Reader Local Signer"
          3) CCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCC "Developer ID Application: Test Org (XYZ9876543)"
             3 valid identities found
        """
        let devPreferred = LocalCodeSigningService.parsePreferredIdentity(fromFindIdentityOutput: developerIDOutput)
        try check(devPreferred?.sha1 == "CCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCC", "Developer ID Application must win priority.")
        try check(devPreferred?.isAppleDeveloper == true, "Developer ID Application must set isAppleDeveloper = true.")

        let appleDevOutput = """
          1) BBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBB "MurMur Reader Local Signer"
          2) AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA "Apple Development: Test User (ABCDE12345)"
             2 valid identities found
        """
        let appleDevPreferred = LocalCodeSigningService.parsePreferredIdentity(fromFindIdentityOutput: appleDevOutput)
        try check(appleDevPreferred?.sha1 == "AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA", "Apple Development must win over local signer.")
        try check(appleDevPreferred?.isAppleDeveloper == true, "Apple Development must set isAppleDeveloper = true.")

        let localOnlyOutput = """
          1) BBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBB "MurMur Reader Local Signer"
             1 valid identities found
        """
        let localPreferred = LocalCodeSigningService.parsePreferredIdentity(fromFindIdentityOutput: localOnlyOutput)
        try check(localPreferred?.sha1 == "BBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBB", "Local signer should be picked when no Apple cert exists.")
        try check(localPreferred?.isAppleDeveloper == false, "Local signer must set isAppleDeveloper = false.")

        let emptyOutput = "     0 valid identities found\n"
        try check(LocalCodeSigningService.parsePreferredIdentity(fromFindIdentityOutput: emptyOutput) == nil, "0 valid identities must return nil.")

        let root = try makeTemporaryRoot()
        defer { try? FileManager.default.removeItem(at: root) }
        let appURL = root.appending(path: "dist/MurMur Reader.app", directoryHint: .isDirectory)
        let runner = StubCommandRunner { _, _, _ in
            CommandExecutionOutput(exitCode: 0, stdout: "Signed OK\n")
        }
        let service = LocalCodeSigningService(runner: runner)
        let result = try await service.enablePersistentSigning(repoRoot: root, appBundleURL: appURL)
        try check(result == .readyToRelaunch(appBundleURL: appURL), "enablePersistentSigning must return readyToRelaunch.")
        try check(runner.recordedCommands.count == 1, "Expected 1 resign command call.")
        let recorded = runner.recordedCommands[0]
        try check(recorded.executable == "/bin/bash", "Expected /bin/bash executable, got \(recorded.executable).")
        try check(recorded.arguments == ["Scripts/setup-local-codesign.sh", "--resign-app", appURL.path], "Unexpected args: \(recorded.arguments)")
        try check(recorded.workingDirectory == root, "Expected workingDirectory == repoRoot.")
    }

    private static func apiKeyVaultRejectsCorruptVaultRecoversMissingIndexAndCleansGhostLegacyBadges() throws {
        let root = try makeTemporaryRoot()
        defer { try? FileManager.default.removeItem(at: root) }
        let fileStore = FileStore(rootDirectory: root)
        let keychain = InMemoryKeychainStore()

        // 1. Ghost legacy badge cleanup when a legacy item is externally deleted before migration
        let deepSeekAccount = NativeSpeakerKeychainAccount.apiKeyAccount(forPresetID: "deepseek")
        let geminiAccount = NativeSpeakerKeychainAccount.apiKeyAccount(forPresetID: "gemini")
        try keychain.save("sk-deepseek-1", account: deepSeekAccount)
        try keychain.save("AIza-gemini-2", account: geminiAccount)

        let vaultStore = APIKeyVaultStore(secretStore: keychain, fileStore: fileStore, cacheInMemory: true)
        let firstBootstrap = vaultStore.bootstrapIndexWithoutPrompting(activePresetID: "deepseek")
        try check(firstBootstrap.configuredProviderPresetIDs == ["deepseek", "gemini"], "Expected both legacy presets in initial bootstrap.")

        try keychain.delete(account: geminiAccount)
        let secondBootstrap = vaultStore.bootstrapIndexWithoutPrompting(activePresetID: "deepseek")
        try check(secondBootstrap.configuredProviderPresetIDs == ["deepseek"], "Externally deleted legacy key must not leave a ghost badge: \(secondBootstrap.configuredProviderPresetIDs)")

        // 2. Migrate into consolidated vault, then delete ConfiguredAPIKeysIndex.json on disk:
        //    bootstrap must keep activePresetID enabled with 0 decrypt reads, and unlock must restore full index.
        try keychain.save("AIza-gemini-2", account: geminiAccount)
        _ = try vaultStore.unlockAndMigrateIfNeeded(activePresetID: "deepseek")
        let indexURL = root.appending(path: ConfiguredAPIKeysIndex.fileName)
        try FileManager.default.removeItem(at: indexURL)

        let readsBeforeRebootstrap = keychain.decryptReadCallCount
        let freshVaultAfterIndexLoss = APIKeyVaultStore(secretStore: keychain, fileStore: fileStore, cacheInMemory: true)
        let recoveredBootstrap = freshVaultAfterIndexLoss.bootstrapIndexWithoutPrompting(activePresetID: "deepseek")
        try check(keychain.decryptReadCallCount == readsBeforeRebootstrap, "Re-bootstrapping after index file deletion must still trigger 0 decrypt reads.")
        try check(recoveredBootstrap.configuredProviderPresetIDs.contains("deepseek"), "Active preset must stay enabled when non-empty vault exists in Keychain.")
        _ = try freshVaultAfterIndexLoss.unlockAndMigrateIfNeeded(activePresetID: "deepseek")
        try check(freshVaultAfterIndexLoss.currentIndex.configuredProviderPresetIDs == ["deepseek", "gemini"], "Unlocking must rebuild the exact full provider index.")

        // 3. Corrupt non-JSON data in consolidatedVaultV1 must throw KeychainError.invalidData rather than being silently overwritten
        try keychain.save("{not-valid-json", account: NativeSpeakerKeychainAccount.consolidatedVaultV1)
        let corruptVaultStore = APIKeyVaultStore(secretStore: keychain, fileStore: fileStore, cacheInMemory: true)
        var rejectedCorruptOverwrite = false
        do {
            try corruptVaultStore.saveProviderKey("sk-openai-new", forPresetID: "openai", activePresetID: "deepseek")
        } catch KeychainError.invalidData {
            rejectedCorruptOverwrite = true
        }
        let rawCorruptStillIntact = try keychain.read(account: NativeSpeakerKeychainAccount.consolidatedVaultV1)
        try check(rejectedCorruptOverwrite, "Saving over an unreadable/corrupt vault must throw KeychainError.invalidData.")
        try check(rawCorruptStillIntact == "{not-valid-json", "Corrupt vault entry must not be silently overwritten.")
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

    private static func makeTextLayerPDF(text: String, url: URL) throws {
        let pageBounds = CGRect(x: 0, y: 0, width: 612, height: 792)
        let data = NSMutableData()

        guard let consumer = CGDataConsumer(data: data),
              let context = CGContext(consumer: consumer, mediaBox: nil, nil) else {
            throw CheckFailure("Could not create text-layer PDF context.")
        }

        context.beginPDFPage([kCGPDFContextMediaBox as String: pageBounds] as CFDictionary)
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(cgContext: context, flipped: false)

        let attributes: [NSAttributedString.Key: Any] = [
            .font: NSFont.systemFont(ofSize: 18),
            .foregroundColor: NSColor.black
        ]
        text.draw(in: NSRect(x: 72, y: 640, width: 468, height: 80), withAttributes: attributes)

        NSGraphicsContext.restoreGraphicsState()
        context.endPDFPage()
        context.closePDF()

        try (data as Data).write(to: url, options: [.atomic])
    }

    private static func makeBlankPDF(url: URL) throws {
        let pageBounds = CGRect(x: 0, y: 0, width: 612, height: 792)
        let data = NSMutableData()

        guard let consumer = CGDataConsumer(data: data),
              let context = CGContext(consumer: consumer, mediaBox: nil, nil) else {
            throw CheckFailure("Could not create blank PDF context.")
        }

        context.beginPDFPage([kCGPDFContextMediaBox as String: pageBounds] as CFDictionary)
        context.setFillColor(NSColor.white.cgColor)
        context.fill(pageBounds)
        context.endPDFPage()
        context.closePDF()

        try (data as Data).write(to: url, options: [.atomic])
    }
}

private struct CheckFailure: Error, CustomStringConvertible {
    let description: String

    init(_ description: String) {
        self.description = description
    }
}

private struct StubOCRService: OCRService {
    let text: String

    func recognizeText(from imageURL: URL) async throws -> String {
        text
    }

    func recognizeText(from cgImage: CGImage) async throws -> String {
        text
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

private final class InMemoryKeychainStore: KeychainStoring, @unchecked Sendable {
    private let lock = NSLock()
    private var storage: [String: String] = [:]
    var failOnSave = false
    var simulateAccessDenied = false
    private(set) var decryptReadCallCount = 0
    private(set) var attributeProbeCallCount = 0

    func save(_ value: String, account: String) throws {
        lock.lock()
        defer { lock.unlock() }
        if failOnSave {
            throw KeychainError.unexpectedStatus(-1)
        }
        storage[account] = value
    }

    func read(account: String) throws -> String? {
        lock.lock()
        defer { lock.unlock() }
        decryptReadCallCount += 1
        if simulateAccessDenied {
            throw KeychainError.unexpectedStatus(errSecAuthFailed)
        }
        return storage[account]
    }

    func delete(account: String) throws {
        lock.lock()
        defer { lock.unlock() }
        storage.removeValue(forKey: account)
    }

    func containsItem(account: String) throws -> Bool {
        lock.lock()
        defer { lock.unlock() }
        attributeProbeCallCount += 1
        return storage[account] != nil
    }
}

private final class StubCommandRunner: CommandRunning, @unchecked Sendable {
    struct RecordedCommand: Sendable {
        let executable: String
        let arguments: [String]
        let workingDirectory: URL?
    }

    private let lock = NSLock()
    private var commands: [RecordedCommand] = []
    private let handler: @Sendable (String, [String], URL?) throws -> CommandExecutionOutput

    init(handler: @escaping (@Sendable (String, [String], URL?) throws -> CommandExecutionOutput)) {
        self.handler = handler
    }

    var recordedCommands: [RecordedCommand] {
        lock.withLock {
            commands
        }
    }

    func run(
        executablePath: String,
        arguments: [String],
        workingDirectory: URL?,
        environment: [String: String],
        timeoutSeconds: TimeInterval
    ) async throws -> CommandExecutionOutput {
        lock.withLock {
            commands.append(RecordedCommand(executable: executablePath, arguments: arguments, workingDirectory: workingDirectory))
        }
        return try handler(executablePath, arguments, workingDirectory)
    }
}

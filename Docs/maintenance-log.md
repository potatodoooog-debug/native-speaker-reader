# MurMur Reader Maintenance Log

This file records important product rounds, verification evidence, issues found, and reusable lessons. It complements Git commits/tags:

- Git commit/tag: source snapshot and rollback point.
- Dashboard: product-facing round history and current launch guidance.
- Maintenance log: debugging lessons and operational notes for future work.

## R91 - Zero-Prompt Keychain Vault, Non-Destructive Deny Recovery & Local Persistent Signer

Date: 2026-12-24

Tag: `r91-keychain-vault-local-signer`

Purpose: eliminate multi-popup macOS Keychain storms, stop Keychain authorization denial from making saved keys appear wiped, and add zero-cost persistent local code signing (`0.48.0` build `48`) so `Update & Relaunch` preserves Keychain ACLs without repeated password prompts.

Implemented:

- Upgraded `Sources/NativeSpeakerCore/KeychainStore.swift` (`KeychainError.isAuthorizationDenied` / `isAccessDenied`, zero-decrypt `containsItem(account:)` via `kSecReturnAttributes: true` without `kSecReturnData`, `replace(_:account:)` delete-then-add for consolidated vault ACL ownership, and `NativeSpeakerKeychainAccount.consolidatedVaultV1 = "api-keys-vault.v1"`).
- Added `Sources/NativeSpeakerCore/APIKeyVaultStore.swift` (`APIKeyVaultPayload`, non-secret `ConfiguredAPIKeysIndex` persisted at `ConfiguredAPIKeysIndex.json`, zero-prompt attribute bootstrap, safe one-time scattered-key migration preserving unread legacy accounts on denial/failure, `NSLock`-protected in-memory session cache, and locked-vault overwrite guards on save/delete).
- Updated `ProviderAPIKeyStore.swift`, `SpeechAPIKeyStore.swift` (preserving `init(secretStore:)` with `indexFileURL: nil, cacheInMemory: false` for isolated tests plus `init(vaultStore:)` for shared session caching and zero-prompt indicator helpers), `AIProviderDiagnostic.swift` (plain-Chinese `钥匙串访问暂未授权` guidance mentioning `未丢失` and `始终允许`), `NativeSpeakerAIValidation/main.swift`, and `AppUpdater.swift` (`LocalCodeSigningStatus` + `LocalCodeSigningService`).
- Added executable `Scripts/setup-local-codesign.sh` (explicit `/usr/bin/openssl`, `/usr/bin/security`, and `/usr/bin/codesign`, idempotent 10-year `"MurMur Reader Local Signer"` identity, atomic fresh-inode `.signing.app` re-sign) and updated `Scripts/package-macos-app.sh` (`0.48.0` build `48`, auto-selected identity priority `Developer ID Application:` → `Apple Development:` → `MurMur Reader Local Signer` → `-`, stamping `NSRCodeSigningMode` into `Info.plist`).
- Updated `AIServiceStatus.swift` (`.keychainLocked`), `ReaderViewModel.swift` (shared `apiKeyVaultStore`, zero-prompt cold start/doc switch/Settings browse, `autoSyncModelsIfNeeded` gated on `isUnlockedInMemory`, `isKeychainAccessDenied` / `isAuthorizingKeychain`, in-place `authorizeKeychainAccess(resumePendingExplain:)`, `enablePersistentLocalSigning()` with relaunch, `0.48.0` / `48` fallback), `SettingsComponents.swift` (`KeychainLockedBanner`), `ExplanationPanel.swift` (plus responsive `ViewThatFits` fix preventing `720pt` half-screen truncation of `Explain Selection ⌘↩`), `SettingsModelsTab.swift` (preserving `key.fill` badges + `Keychain Locked` amber badge), `SettingsVoiceTab.swift`, `SettingsGeneralTab.swift` (`Update signing` + 1-click `开启升级免密保护`), and `UpdateSheet.swift`.
- Added 6 deterministic TDD checks in `Sources/NativeSpeakerCoreChecks/main.swift` (`InMemoryKeychainStore` extended with `containsItem`, `simulateAccessDenied`, `decryptReadCallCount`, `attributeProbeCallCount`) and verified 12 Light/Dark headless renders (`1320×840`, `720×760`, `720×640`).
- Synced `STATE.md` (including R92 & R93 roadmap notes in `Next Candidate Tasks`), `README.md`, `Docs/manual-app-smoke-test.md`, `Docs/technical-tester-quickstart.md`, `Docs/friend-beta-test-guide.md`, and `Docs/friend-beta-handoff-message.md` to `0.48.0` build `48`.
- Review pass (`r91-keychain-vault-local-signer-review`): bypassed Keychain unlock in `toggleSpeak` when stopping active speech or playing cached online TTS clips (`SpeechService.hasCachedOnlineClip`), avoided unnecessary Keychain decrypts on non-key Settings saves / `Use Provider` switches (`persistInspectorDraft`), moved remaining Keychain reads/saves off `@MainActor` (`Task.detached`), eliminated duplicate `.keychainLocked` error banners in `Settings > Models / Voice` and cleared stale Settings error messages + triggered `autoSyncModelsIfNeeded` upon `authorizeKeychainAccess`, hardened `APIKeyVaultStore` against corrupt vault JSON overwrites / missing `ConfiguredAPIKeysIndex.json` / externally deleted legacy ghost badges (plus TDD check `apiKeyVaultRejectsCorruptVaultRecoversMissingIndexAndCleansGhostLegacyBadges`), staged `package-macos-app.sh` and `setup-local-codesign.sh --resign-app` inside `${TMPDIR:-/tmp}` with `ditto --noextattr` to prevent iCloud `fileproviderd` `FinderInfo` races during `--strict` verification, and refined `KeychainLockedBanner` / `开启升级免密保护` button alignment, contrast, and `Locked · <Provider>` header pill across 8 Light/Dark renders.

User value:

- Cold start, document switching, and Settings browsing trigger **0** Keychain password prompts while keeping every configured provider's `key.fill` badge visible.
- All provider, speech, and legacy keys migrate safely into one Keychain vault (`api-keys-vault.v1`), cutting the worst-case popup count from `5–15` down to at most `1`.
- Clicking Deny never makes saved keys look vanished or lets writes overwrite a locked vault; a calm amber banner explains how to click `始终允许` and lets users resume Explain in place.
- Both new Agent installs (`Scripts/setup-local-codesign.sh`) and existing updaters (1-click `开启升级免密保护` in `Settings > General > Updates`) gain persistent local signing so future `Update & Relaunch` builds stay seamless.

Verification:

- `swift build`
- `swift run NativeSpeakerCoreChecks`
- `swift run NativeSpeakerExplainQualityChecks`
- `swift run NativeSpeakerSmokeTests`
- `Scripts/verify-round.sh --no-ai-validation`
- `bash -n Scripts/setup-local-codesign.sh Scripts/package-macos-app.sh Scripts/update-local.sh`
- `git diff --check`
- Headless visual aesthetic gate (12 Light/Dark renders across `1320×840`, `720×760`, and `720×640`; fixed `720pt` narrow `Explain Selection ⌘↩` truncation & Chinese line-wrapping; cleaned temporary `/tmp/nsr-r91-*` files)
- `NSR_CREATE_DESKTOP_ALIAS=1 Scripts/package-macos-app.sh` + `codesign --verify --deep --strict "dist/MurMur Reader.app"` (`0.48.0` build `48`)

Reusable lesson:

- Keep non-secret existence indices (`ConfiguredAPIKeysIndex.json`) strictly separate from Keychain secrets and probe via `kSecReturnAttributes: true` (never `kSecReturnData`) so macOS UI state remains truthful with zero decrypt prompts; always re-sign macOS app bundles via a fresh staging copy (new Mach-O inode) to avoid Apple Silicon `cs_blobs` `SIGKILL`.

## R90 - Pure Reading & Clean Voice Upgrade

Date: 2026-12-21

Tag: `r90-pure-reading-clean-voice`

Purpose: deliver independent zero-width collapsible `Library` and `Explain` panels, eliminate the `Layout` vs `Focus` toolbar collision, add `720pt` MacBook half-screen ergonomics and reading/speech keyboard shortcuts (`⌘\`, `⌥⌘\`, `⇧⌘R`, `⌥⌘L`, `Esc`), and fix the root cause of Gemini TTS reading English prompt instructions aloud before selected text (`0.47.0` build `47`).

Implemented:

- Added `Sources/NativeSpeakerCore/WorkspaceLayout.swift` (`WorkspaceColumnBounds`, `WorkspaceColumnConstraints`, `WorkspaceColumnProportions`, `WorkspacePanelVisibility`, `WorkspaceColumnWidths`, `WorkspaceLayoutCalculator`) handling all 4 panel-visibility modes (`3-col`, `Reader+Explain`, `Library+Reader`, `Pure Reader`), exact `5pt` divider accounting, `720pt` narrow-window floor scaling, and hidden-column proportion preservation during 2-column handle drags.
- Updated `Sources/NativeSpeakerCore/SpeechSynthesisClient.swift` so Gemini `parts[0].text` is strictly verbatim user text, accent/style/emotion directives travel via structured `parts[0].speechMetadata.style` (omitted upfront for legacy `2.5` models), and HTTP 400 `speechMetadata` schema rejections automatically retry once without `speechMetadata` while keeping text verbatim.
- Updated `Sources/NativeSpeakerCore/SpeechAudioCache.swift` with `geminiCacheNamespace = "gemini-v2"` so previously cached Gemini WAV clips containing spoken prompt prefixes are bypassed without disturbing OpenAI, xAI Grok, or Custom caches.
- Refactored `LayoutPreset.swift`, `NativeSpeakerReaderApp.swift`, `ContentView.swift`, `RootView.swift`, `ReaderViewModel.swift`, and `Scripts/package-macos-app.sh` (`0.47.0` build `47`): persisted `@AppStorage` `isLibraryVisible` / `isExplainVisible` toggles with ephemeral `isExplainFocus`, single persistent `ReaderPane` identity inside `HStack(spacing: 0)`, leading `[sidebar.left]` and trailing `[sidebar.right]` icon toggles, merged `Layout` menu (`All Panels`, `Pure Reader`, `Explain Focus`) removing the separate `Focus` menu, smart auto-expand on `Explain ⌘↩` and `★ N` review jumps, `720×640` min window size, shortcuts (`⌘\`, `⌥⌘\`, `⇧⌘R`, `⌥⌘L`), and Swift-6-safe `Esc` local key monitor for stopping speech.
- Added 5 deterministic TDD checks in `Sources/NativeSpeakerCoreChecks/main.swift` using temp dirs and `StubURLProtocol` (zero real Keychain/live API/production storage) and completed Light & Dark headless visual inspection across `1320×840` and `720×760` (`3-col`, `Reader+Explain`, `Pure Reader`).
- Synced `STATE.md`, `README.md`, `Docs/manual-app-smoke-test.md`, `Docs/friend-beta-test-guide.md`, `Docs/friend-beta-handoff-message.md`, and `Docs/technical-tester-quickstart.md` to `0.47.0` build `47`.
- Review pass (`r90-pure-reading-clean-voice-review`): auto-expanded collapsed `Explain` panel when opening a saved Favorite/History item from `LibrarySidebar` (`onChange(of: viewModel.historyDetailOpenToken)`), hardened `Esc` speech-stop monitor against child sheets/confirmation dialogs (`keyWindow?.sheetParent != nil` and `!showingFileImporter`), captured `dragStartProportions` in `beginLayoutDrag` to eliminate cumulative proportion drift during 2-column handle drags, visually re-verified 6 Light/Dark `1320×840` & `720×760` NSWindow renders, and refreshed the signed `dist/MurMur Reader.app` bundle.

User value:

- Readers can collapse `Library` and/or `Explain` down to zero-width for calm 2-column or Pure Reader immersion (even on a `720pt` MacBook half-screen) without losing scroll position, PDF zoom, or active selection, and stop playback immediately with `Esc`.
- Gemini 3.8 TTS now reads only the selected English text verbatim with no spoken `"Read aloud (...):"` prefix, and stale pre-R90 cached audio is invalidated automatically.

Verification:

- `swift build`
- `swift run NativeSpeakerCoreChecks`
- `swift run NativeSpeakerExplainQualityChecks`
- `swift run NativeSpeakerSmokeTests`
- `Scripts/verify-round.sh --no-ai-validation`
- `git diff --check`
- Headless visual aesthetic gate (`1320×840` & `720×760`, Light & Dark, 5 layout states; temporary `/tmp/nsr-r90-*.png` cleaned after review)
- `NSR_CREATE_DESKTOP_ALIAS=1 Scripts/package-macos-app.sh` + `codesign --verify --deep --strict "dist/MurMur Reader.app"` (`0.47.0` build `47`)

Reusable lesson:

- Keep `ReaderPane` in one persistent structural slot (never switching between separate `if/else` workspace builders) so toggling sidebars preserves AppKit `NSTextView`/`PDFView` scroll and selection state natively; keep `NSEvent.addLocalMonitorForEvents` closures Swift-6-safe by extracting primitive key fields before calling `MainActor.assumeIsolated`.

## R89 - Friend Beta & Agent-Install Readiness

Date: 2026-12-16

Tag: `r89-agent-install-beta-readiness`

Purpose: upgrade MurMur Reader's GitHub entry point, agent instruction files, and friend-beta docs from the stale `0.40.0` manual-zip era to `0.46.0` build `46` (zero Swift/script changes) so both technical and non-technical friends can hand the GitHub URL directly to their AI Agent for a quarantine-free local install that preserves built-in `Update & Relaunch`, while collecting structured feedback and a Next-Milestone Vote for R90.

Implemented:

- Prepended a 3-line external Install/Test Agent guardrail to `CLAUDE.md` and `AGENTS.md` routing install-only agents strictly to `README.md` (`Quick Install`) and `Docs/technical-tester-quickstart.md` without editing tracked files, running `git commit`/`git push`, or modifying `~/.claude/CLAUDE.md`.
- Added `## Quick Install (For Friends & AI Agents)` to `README.md` (`swift --version` 6.0+ check, persistent non-iCloud `~/MurMurReader` clone path, `NSR_CREATE_DESKTOP_ALIAS=1 Scripts/package-macos-app.sh` with no `node` dependency, no-copy-to-Applications guardrail, post-update Keychain `Always Allow` & shell-proxy `Copy Command` notes, and a 3-line API Key & Voice cheat sheet), and resolved 5 stale `README.md` contradictions (`0.40.0` zip, OpenAI-only Explain, `NSR_INSTALL_TO_APPLICATIONS=1` updater note, personal machine CLT note, and per-document scroll-memory / return-to-current accuracy).
- Rewrote `Docs/technical-tester-quickstart.md`, `Docs/friend-beta-test-guide.md`, and `Docs/friend-beta-handoff-message.md` for `0.46.0` UI (`Bookshelf (⌘0)`, `Aa`, floating pill `Explain ⌘↩` / `Listen` / `Copy`, `追问笔记`, `★ N` sidebar & `← Current`, `Settings (⌘,)` `Models | Voice | General`, `Test & Activate`, `Test Voice`, `Check for Updates...` → `Local Git build`) with a copy-paste Agent install prompt and a 1-question Next-Milestone Vote.
- Narrowly updated `Docs/manual-app-smoke-test.md` (`Friend Beta Handoff Check`, `Technical Tester Quickstart Check`, and the stale R81 footer note), updated `STATE.md`, and deleted the stale untracked `dist/MurMur Reader-0.40.0-friend-beta.1-macos-arm64.zip`.

User value:

- Friends can install and launch `MurMur Reader` via their own AI Agent or Terminal from GitHub without Gatekeeper quarantine prompts, and keep receiving one-click `Update & Relaunch` builds seamlessly.
- Non-programmers get a clear 3-line China-direct API key & free/shared `Voice` cheat sheet, while feedback now includes a focused Next-Milestone Vote to prioritize R90.

Verification:

- `Scripts/verify-round.sh --no-ai-validation`
- `git diff --check`
- `git diff --name-only` (9 tracked markdown files only; zero `Sources/`, `Package.swift`, `Scripts/`, `Docs/dashboard.html`, or `Docs/assets/` changes)
- Stale label & hardcoded home-path `grep` audits (clean)
- `ls -la dist/`, `codesign --verify --deep --strict "dist/MurMur Reader.app"`, and `PlistBuddy` (`0.46.0` build `46`)

Reusable lesson:

- Always guard `CLAUDE.md` and `AGENTS.md` against external install-only agents, specify a persistent non-iCloud clone path (`~/MurMurReader`), and state auto-update path invariants upfront so local `.app` installs do not break `Update & Relaunch`.

## R88 - Settings & Voice Clarity Upgrade

Date: 2026-12-16

Tag: `r88-settings-voice-clarity`

Purpose: upgrade Settings clarity and Voice reliability with a 5-file modular `SettingsSheet` split, 2-group `OFFICIAL` / `PROXY & CUSTOM` sidebar, late-2026 model defaults + declarative `deprecatedModelAliases` healing, persistent Chat+TTS `/models` cache (`DiscoveredModelsCache.json`) with silent 24h auto-sync, Combo `Models ▾` picker, 400 unsupported-model 1-click `改用 <model> 并重测`, locked `Protocol` on official/proxy presets, open string-backed `gemini-3.8-flash-lite-tts` & gender-labeled `SpeechVoiceOption` decoupled from `Style`, and inline `Settings > Voice` playback latency/fallback diagnostics at `0.46.0` build `46`.

Implemented:

- Added `Sources/NativeSpeakerCore/AIModelCatalogCache.swift` (`CachedModelCatalogEntry`, `AIModelCatalogCache` at `DiscoveredModelsCache.json`, 24h TTL, normalized `baseURL` matching, backwards-compatible `ttsModels` decoding) and extended `AIModelDiscoveryClient.swift` with `AIModelDiscoveryCatalog` (`chatModels` + `ttsModels`) and expanded non-chat filters (`imagen`, `veo`, `aqa`, `rerank`, `bge-`, `flux`, `stable-diffusion`, `sora`, `transcribe`, `speech`, `live-`/`-live`).
- Simplified `AIProviderCategory` in `AIProviderPreset.swift` to `.official` (8 presets) and `.proxyAndCustom` (3 presets) with `chineseHint`, upgraded all preset default/recommended models to late-2026 IDs (`gpt-6-luna`, `deepseek-flash` without retired `deepseek-chat`, `gemini-3.8-flash` + Gemini 4 lineup, `qwen3.6-flash`, `google/gemini-3.8-flash`, `deepseek-ai/DeepSeek-V4.1-Flash`), added `allowsProtocolSelection` and declarative `deprecatedModelAliases` auto-healing, updated `AIClient.swift` (`gpt-6-luna` default + `AIEndpointKind.plainChineseDescription`), and upgraded `AIProviderDiagnostic.swift` with `suggestedModel` + `"supported api model"` / `"unsupported model"` 400 classification (`模型名称不受支持或不存在`).
- Upgraded `ReaderPreferences.swift` & `SpeechSynthesisClient.swift` with open declarative `SpeechModelOption` (`"gemini-3.8-flash-lite-tts"` default, `"gpt-4o-mini-tts"` default) and `SpeechVoiceOption` (explicit gender + tone labels decoupled from `SpeechStylePreset`), 15s timeout, concise anti-drift Gemini prompt, `tts-1` `instructions` omission, and `SpeechService.swift` `SpeechPlaybackResult` telemetry + plain-Chinese `fallbackReasonMessage`.
- Updated `ReaderViewModel.swift` (`AIModelCatalogCache` hydration, Settings-only 24h silent auto-sync, manual `Sync` auto-opening `ModelPickerPopover`, `applySuggestedModelAndRetest`, `availableSpeechModels(for:)`, `0.46.0` / `46` fallback) and split `SettingsSheet.swift` into `SettingsSheet.swift`, `SettingsModelsTab.swift`, `SettingsVoiceTab.swift`, `SettingsGeneralTab.swift`, and `SettingsComponents.swift`, verified via `680×560` Light & Dark headless aesthetic inspection.
- Added 6 deterministic TDD checks in `Sources/NativeSpeakerCoreChecks/main.swift` using temp dirs, `InMemoryKeychainStore`, isolated `UserDefaults`, and `StubURLProtocol`, and bumped `Scripts/package-macos-app.sh` to `0.46.0` build `46`.
- Review pass (`r88-settings-voice-clarity-review`): moved `/models` Keychain lookup off `@MainActor` (`Task.detached`) and gated `autoSyncModelsIfNeeded` strictly on known saved keys so browsing unconfigured providers never triggers main-thread Keychain reads; triggered `/models` auto-sync right after `testAndActivateSelectedProviderAsync` succeeds, guarded `AIModelCatalogCache.save` / `isFresh` against empty catalogs and negative clock skew, and restored cached TTS catalogs on `cancelSettingsEdits()`; hardened Gemini TTS model path encoding by stripping optional `"models/"` prefixes and rejecting invalid path slashes; added custom-voice fallback option in `SettingsVoiceTab` `Picker`, clarified optional shared-key prompt, removed floating `· ` before right-aligned latency ms, made `SettingsModelsTab` Base URL hint reflect active `endpointKind` (`/chat/completions`, `/responses`, `/messages`), updated stale `"Fetch"` copy in `AIProviderDiagnostic`, compacted Case C 400 suggestions so `Server detail` fits cleanly at `680×560`, and re-verified clean `codesign --verify --deep --strict`.

User value:

- Settings clearly separates Explain (`Models`) from Pronunciation (`Voice`), protects official/proxy presets from accidental protocol changes, caches `/models` across restarts for instant Chat + TTS selection, and offers 1-click recovery on deprecated/unsupported model 400 errors.
- Gemini TTS defaults to low-latency `gemini-3.8-flash-lite-tts` with explicit gendered voice selection locked across style changes and immediate inline ms latency or Chinese fallback feedback right inside `Settings > Voice`.

Verification:

- `swift build`
- `swift run NativeSpeakerCoreChecks`
- `swift run NativeSpeakerExplainQualityChecks`
- `swift run NativeSpeakerSmokeTests`
- `Scripts/verify-round.sh --no-ai-validation`
- `NSR_CREATE_DESKTOP_ALIAS=1 Scripts/package-macos-app.sh`
- `codesign --verify --deep --strict "dist/MurMur Reader.app"`

Reusable lesson:

- Decoupling voice identity (`SpeechVoiceOption`) from delivery style (`SpeechStylePreset`) and storing open string TTS model IDs fed by `GET /models` avoids silent gender flips and enum lock-in when providers ship new TTS models.

## R87 - Settings & External Model Studio Redesign

Date: 2026-12-15

Tag: `r87-settings-provider-studio`

Purpose: replace the single-column Settings form and fragile connection check with a 3-tab (`Models | Voice | General`) native macOS Provider Studio supporting an 11-provider declarative registry, `China / Global` region switching, native Anthropic Messages (`/v1/messages`), fast 15s connection handshake with latency readout, live `/models` discovery, keystroke-safe draft editing, safe inspector isolation, and plain-Chinese diagnostics with secret-redacted `Server detail` at `0.45.0` build `45`.

Implemented:

- Expanded `AIProviderPreset.swift` into an 11-entry declarative registry (`OpenAI`, `DeepSeek`, `Gemini`, `Anthropic`, `Kimi / Moonshot`, `Qwen / Bailian`, `GLM / Zhipu`, `MiniMax`, `OpenRouter`, `SiliconFlow`, `Custom`) grouped by `AIProviderCategory`, with `China / Global` `AIProviderRegionEndpoint` switching (defaulting to `China` while matching both regional URLs), `AIRecommendedModel` pills, `consoleURL(for:)`, `isModified(from:)`, `AIProviderPresetMemory.reset(for:)`, and DeepSeek default update to `"deepseek-flash"` plus `healLegacyConfiguration(_:)` auto-healing untouched `"deepseek-v4-flash"` in `AIProviderSettingsStore.swift`.
- Upgraded `AIClient.swift` with `AIEndpointKind.anthropicMessages` (`/v1/messages` with `x-api-key` + `anthropic-version: 2023-06-01`), `AIConnectionPingResult` (`latencyMilliseconds`, `model`), 15s lightweight `testConnection(apiKey:)` (`"Reply with OK."` + `reasoning_content` tolerance), and shared `AISecretRedactor` masking `Bearer`, `sk-`, `AIza`, and `xai-` tokens.
- Added `AIModelDiscoveryClient.swift` (`GET /models` for OpenAI-compatible Bearer and Anthropic `x-api-key`, Gemini `"models/"` prefix normalization, and non-chat model filtering), upgraded `AIProviderDiagnostic.swift` with plain-Chinese classification (`402`, region-aware `401/403`, `404/400` model-not-found, `400/422` protocol mismatch, `429/5xx`, `URLError`) plus sanitized `rawDetail`, and extended `SpeechAPIKeyStore.swift` so `.gemini` speech also reuses `api-key.gemini` (`usesSharedProviderKey`).
- Redesigned `SettingsSheet.swift` (`680×540` min, `720×640` ideal) into `Models | Voice | General` tabs with `Done` dismissal, master-detail provider list, `China | Global` capsule, `Get Key ↗`, draft-only plaintext reveal toggle, `Fetch` searchable model popover, recommended model chips, collapsible `Advanced` + `Reset Default`, sticky `Test & Activate` / `Save` / `Use Provider` bar, and updated `AIServiceStatus.swift`, `DiagnosticSuggestionList.swift`, `ExplanationPanel.swift`, `ReaderViewModel.swift`, and `Scripts/package-macos-app.sh` (`0.45.0` build `45`).
- Added 7 deterministic TDD checks in `Sources/NativeSpeakerCoreChecks/main.swift` using temp dirs, `InMemoryKeychainStore`, isolated `UserDefaults`, and `StubURLProtocol`, and passed Light/Dark headless visual aesthetic inspection across all 4 Settings states.
- Review pass (`r87-settings-provider-studio-review`): stopped `testAndActivateSelectedProviderAsync()` from writing unverified failing `apiKeyDraft` values into Keychain or clearing the draft field before `testConnection` succeeds; tracked `persistedPresetMemory` separately from session `providerPresetMemory` so `China | Global` region switches and `Reset Default` accurately mark `hasUnsavedSettingsChanges` and surface `Save`; added generation/cancellation guards on `Test & Activate` and `Fetch` so switching presets or closing Settings never leaks in-flight results across presets; preserved selected `presetID` identity & dual-region hints in `AIProviderDiagnostics.diagnose(_:configuration:presetID:)` even when `Base URL` was edited; guarded `502/503` load-balancer messages from false-positive `402` balance classification; stripped closed `<think>...</think>` blocks in `ExplanationResultParser` and follow-up parsing plus `x-api-key` secret redaction; routed `Save` / `Activate Anyway` validation errors through unified plain-Chinese diagnostics; unified `SettingsSheet` selection palette on `Color.teal`, placed inline diagnostics directly beneath `Model` so `Server detail` renders unclipped, and verified `680pt` min-width single-line header layout via Light/Dark headless renders.

User value:

- Users can set up DeepSeek, Gemini, Anthropic, Kimi, Qwen, GLM, MiniMax, OpenRouter, SiliconFlow, or Custom gateways from one calm master-detail workspace with 1-click `China / Global` region switching, live `/models` discovery, and instant recommended model pills.
- Connection failures now explain the exact cause in plain Chinese (`402` balance, `401` China/Global key mismatch, `404/400` unknown model, protocol mismatch) without breaking the user's currently active working provider.

Verification:

- `swift build`
- `swift run NativeSpeakerCoreChecks`
- `swift run NativeSpeakerExplainQualityChecks`
- `swift run NativeSpeakerSmokeTests`
- `Scripts/verify-round.sh --no-ai-validation`
- `NSR_CREATE_DESKTOP_ALIAS=1 Scripts/package-macos-app.sh`
- `codesign --verify --deep --strict "dist/MurMur Reader.app"`

Reusable lesson:

- Never normalize bound SwiftUI `TextField` strings inside `onChange` during typing; trimming and applying default fallbacks only on commit (`Save`, `Test & Activate`, `Fetch`, or preset switch) eliminates space-eating and empty-field snapback bugs.

## R86 - Expressive Neural Speech + Follow-up Q&A

Date: 2026-12-14

Tag: `r86-expressive-speech-followup`

Purpose: upgrade pronunciation to support 5 voice engine presets (`System Offline`, `Gemini`, `xAI Grok`, `OpenAI`, `Custom`) with per-engine Keychain isolation, disk LRU audio caching, and offline interjection anti-spelling fallback, and add contextual Follow-up Q&A study annotations (`追问笔记`) inside `ExplanationNoteView` at `0.44.0` build `44`.

Implemented:

- Added `SpeechAPIKeyStore.swift` (`speech-api-key.<engineID>` with safe `.openAI` fallback to `api-key.openai`), `OfflineSpeechTextNormalizer.swift` (conservative interjection/stretched-word normalization applied strictly before offline `AVSpeechSynthesizer`), `SpeechAudioCache.swift` (SHA-256 disk LRU cache under `SpeechCache/` with 50 MB / 200-clip cap), and `SpeechSynthesisClient.swift` (`SpeechSynthesisRequest` with `emotionHint` seam, pure-Swift `WAVEncoder.wrapPCM16Mono`, and `OnlineSpeechSynthesisClient` for Gemini `x-goog-api-key` + 24kHz PCM->WAV, xAI Grok `/v1/tts`, OpenAI `gpt-4o-mini-tts`, and Custom `/audio/speech`, plus `AIza...` / `sk-...` redaction).
- Extended `KeychainStore.swift` (`speechAPIKeyAccount`), `FileStore.swift` (`speechCacheDirectory`), `ReaderPreferences.swift` (`SpeechEngineKind`, `SpeechStylePreset`, `SpeechCustomConfiguration`, `SpeechRatePreset.audioPlayerRate`/`promptGuidance` while keeping `hasCustomTypography`/`resetTypographyDefaults` isolated), `Models.swift` (`ExplanationFollowUp` and backwards-compatible `LookupHistoryItem.followUps`), `ExplanationPromptTemplate.swift` (`FollowUpRequest`, `makeFollowUpPrompt`), `ExplanationResultParser.swift` (`parsePlainTextFromResponsesData`), `AIClient.swift` (`askFollowUp` on `OpenAIResponsesClient` and `PreviewAIClient`), `ReadingRepository.swift` (`appendFollowUp`, `deleteFollowUp`), and `HistoryQuery.swift` (follow-up search + `"追问笔记"` clipboard section).
- Upgraded `SpeechService.swift` (hybrid `AVAudioPlayer` + `AVSpeechSynthesizer`, `loadingSpeechID`, `playbackGeneration` cancellation guard, Swift-6-safe `nonisolated` delegates, instant offline fallback with toast reason, and `installedOfflineVoiceQuality`), `ReaderViewModel.swift` (speech Keychain draft/save/remove, cache size/clear, follow-up async guard & persistence, fallback version `0.44.0` / `44`), `ReaderPane.swift` (fixed `28×28` Listen spinner), `ExplanationPanel.swift` (fixed-size Listen spinners + `FollowUpSectionView` with borderless annotations, hover-safe delete, single-line idle composer, focus-revealed 3 quick-ask chips with `0.18s` macOS blur guard, and `ScrollViewReader` auto-scroll), and `SettingsSheet.swift` (`Section("Pronunciation")` 5-tier engine picker, offline voice quality tip, 3-tier style, per-engine key block, cache size/clear, and updated `Section("Privacy")`).
- Bumped `Scripts/package-macos-app.sh` to `0.44.0` build `44` and added 7 deterministic TDD checks in `Sources/NativeSpeakerCoreChecks/main.swift` using temp dirs, `InMemoryKeychainStore`, isolated `UserDefaults`, and `StubURLProtocol`.
- Review pass (`r86-expressive-speech-followup-review`): isolated follow-up failure banners to the active note (`activeNoteID == targetItemID`); aligned `askFollowUp` Demo-mode live-key routing with `AIServiceStatus.make`; canceled in-flight `loadingSpeechID` fetches on selection change, history navigation, and history deletion; validated text provider URL before saving `speechAPIKeyDraft` in `saveAPIKey()`; stopped live mid-typing space trimming on `speechCustomConfiguration` (trimming on persist & synthesis only); prevented Gemini double-speed stacking by keeping Gemini prompt pace neutral while `AVAudioPlayer` applies exact `0.85×/1.0×/1.15×`; mapped malformed Gemini 200 OK JSON cleanly to `invalidAudioResponse`; added `xai-` key redaction; exposed `appliesClientPlaybackRate` on `SpeechAudioCache.cachedClip`; prevented switching to a note with existing follow-ups from falsely auto-scrolling to the bottom; revealed the follow-up composer on focus expansion with Reduce Motion transitions; and fixed macOS grouped-form `SecureField`/`TextField` label compression in `Settings > Pronunciation` (`labelsHidden()` + `prompt:` + `.onSubmit`).

User value:

- Readers can keep zero-setup offline speech (with natural interjection cleanup so `Ohhhh` no longer spells out letters) or switch to expressive Gemini/xAI Grok/OpenAI/Custom neural voices with cached replay and automatic offline fallback.
- Readers can ask contextual follow-up questions directly at the bottom of any study note (with one-click Chinese quick prompts) and search/copy/review saved `追问笔记` alongside the main explanation.

Verification:

- `swift build`
- `swift run NativeSpeakerCoreChecks`
- `swift run NativeSpeakerExplainQualityChecks`
- `swift run NativeSpeakerSmokeTests`
- `Scripts/verify-round.sh --no-ai-validation`
- `NSR_CREATE_DESKTOP_ALIAS=1 Scripts/package-macos-app.sh`
- `codesign --verify --deep --strict "dist/MurMur Reader.app"`

Reusable lesson:

- On macOS SwiftUI, collapsing focus-revealed quick-action chips immediately on `@FocusState` blur drops chip button taps before they fire; a short cancellable `0.18s` blur delay preserves whisper-quiet idle states while guaranteeing reliable chip clicks.
- When loading cached OpenAI/Custom TTS audio from disk (where server-side `speed` was already applied), reset `appliesClientPlaybackRate` by engine before `AVAudioPlayer` playback so non-1.0× speeds are not applied twice.

## R85 - Reader & Explain Studio Redesign + Offline Native Speech

Date: 2026-12-14

Tag: `r85-reader-explain-redesign`

Purpose: overhaul the Reader and Explain workspace into a calm study studio (`Explain | History` segmented panel, unified editorial study-note view, interactive phrase capsules, floating liquid-glass selection pill, `Aa` typography & paper tones, PDF page/zoom/outline navigation, and offline `AVSpeechSynthesizer` English pronunciation) at `0.43.0` build `43`.

Implemented:

- Added `Sources/NativeSpeakerCore/ReaderPreferences.swift` (`ReaderFontFamily`, `ReaderLineSpacing`, `ReaderContentWidth`, `ReaderPaperTone`, `SpeechAccent`, `SpeechRatePreset`, `ReaderPreferences`, and `FloatingSelectionPlacement.calculate`), `Sources/NativeSpeakerCore/HistoryQuery.swift` (`HistoryFilterScope`, `HistoryQuery.filter`, and `HistoryClipboardFormatter`), and `loadReaderPreferences` / `saveReaderPreferences` in `ReadingStateStore.swift` without altering `Library.json` or `History.json`.
- Added Swift-6-safe `Sources/NativeSpeakerApp/SpeechService.swift` (`AVSpeechSynthesizerDelegate` extracting `ObjectIdentifier(utterance)` in `nonisolated` callbacks and updating `activeUtteranceToken` before `stopSpeaking(at: .immediate)`), and extracted shared `RenameDocumentSheet.swift` from `BookshelfView.swift` for `BookshelfView`, `ReaderPane` (`⋯` menu), and `LibrarySidebar` context menu.
- Overhauled `SelectableReadingTextView.swift` (live font/size/spacing/width/`NSColor(name: nil)` light-dark paper tones without resetting scroll or clearing reveal highlights, mouse-up / debounced selection overlay rect, and scroll dismissal) and `PDFKitReadingView.swift` (`PDFOutlineEntry` extraction, `PDFViewportCommand` zoom controls, `.PDFViewScaleChanged`, and selection overlay rect).
- Redesigned `ReaderPane.swift` (decluttered `ReaderHeader` with `Aa` typography popover, PDF `Page X / N` jump / zoom / conditional `Outline` popovers, `⋯` action menu, and floating `FloatingSelectionPill` with `Explain ⌘↩`, `Listen`, `Copy` respecting Reduce Motion & Reduce Transparency) and `ExplanationPanel.swift` (`Explain | History` tabs, unified `ExplanationNoteView` with inline Favorite/Listen/Copy and `PhraseCapsuleFlowLayout`, skeleton loading, and `HistoryQuery` live search with permanently mounted `HistoryRow` controls).
- Wired `ReaderViewModel.swift`, `SettingsSheet.swift` (`Section("Pronunciation")` with accent, speed, and `Test Voice`), `ContentView.swift` (`onOpenSettings` + surface-switch speech stop), bumped `Scripts/package-macos-app.sh` to `0.43.0` build `43`, and added 5 mock-isolated TDD checks in `NativeSpeakerCoreChecks`.
- Review pass (`r85-reader-explain-redesign-review`): guarded programmatic text/style updates in `SelectableReadingTextView` (`isUpdatingTextOrStyle`, delegate bound after initial text/style) and PDF document switches in `PDFKitReadingView` (`isUpdatingDocument`) so mounting, switching PDFs, or `Aa` edits never fire spurious empty selection events that clear explanations or reveal highlights; preserved pending reveals on no-op empty selections; scoped text layout calculation to `ensureLayout(forCharacterRange:)`; deferred AppKit `updateNSView` callbacks out of SwiftUI view updates, deduplicated scroll-dismissal events, preserved `hasPendingOverlayOnMouseUp` during mid-drag auto-scroll, reset PDF `autoScales` on document switch, aligned PDF `.zoomOut` floor to `0.25`, highlighted & auto-scrolled the active PDF `Outline` chapter, and dismissed stale floating pills on resize/zoom/`⌘↩` Explain; split `ReaderPreferences.hasCustomTypography`/`resetTypographyDefaults()` so `Aa > Reset Defaults` never wipes Pronunciation accent/speed; centered narrow-container pill fallback; hardened `SpeechService.bestVoice(for:)` against novelty/Eloquence voices and stopped speech on selection/history/sample changes; added `historyDetailOpenToken` so re-selecting an active History/Favorite row always opens `Explain`; guarded `⌘↩`/`⌘0` shortcuts behind open modal sheets; aligned `ReaderHeader` and `ExplanationPanel` header heights (`54pt`), fixed segmented picker alignment, restructured `ExplanationNoteView.topActionStrip` and `ViewThatFits` History filters for narrow `260–270pt` split-screen columns, and auto-exited `Reader Focus` when Explain starts.

User value:

- Readers can trigger `Explain ⌘↩`, `Listen`, or `Copy` right beside their Text or PDF selection without mouse travel, tune reading typography and warm paper tones without losing their place, jump across PDF pages and outlines, search saved explanations instantly, and hear offline US/UK English pronunciation for passages and key phrases.

Verification:

- `swift build`
- `swift run NativeSpeakerCoreChecks`
- `swift run NativeSpeakerExplainQualityChecks`
- `swift run NativeSpeakerSmokeTests`
- `Scripts/verify-round.sh --no-ai-validation`
- `NSR_CREATE_DESKTOP_ALIAS=1 Scripts/package-macos-app.sh`
- `codesign --verify --deep --strict "dist/MurMur Reader.app"`

Reusable lesson:

- Extract `ObjectIdentifier(utterance)` inside `nonisolated` `AVSpeechSynthesizerDelegate` methods and update the active utterance token before calling `stopSpeaking(at: .immediate)` so Swift 6 concurrency stays strict and cancelled-utterance callbacks cannot clear newly started speech.
- Guard programmatic `NSTextView` text/attribute updates before assigning `delegate` or mutating `textStorage`, and always defer `NSViewRepresentable` callbacks out of `updateNSView` so SwiftUI never loses active explanations, reveal highlights, or view-update integrity.

## R84 - Dedicated Bookshelf

Date: 2026-12-10

Tag: `r84-dedicated-bookshelf`

Purpose: add a dedicated full-window Bookshelf (`BookshelfView`, `Cmd + 0`) with real PDF page-1 and top-aligned screenshot covers, editorial paper covers for text, progress tracking, search/filter/sort, multi-file drag-and-drop import, inline-validated rename, and direct `★ N` favorites review jumps into Reader at `0.42.0` build `42`.

Implemented:

- Added `Sources/NativeSpeakerCore/BookshelfQuery.swift` (`BookshelfFilterKind`, `BookshelfSortOrder`, `BookshelfDisplayStyle`, `BookshelfProgressFormatter`, `BookshelfExcerpt`, `BookshelfDocumentSummary`, and `BookshelfQuery.filterAndSort`) without altering `Library.json`'s 8-field schema.
- Extended `FileStore.swift` (`thumbnailsDirectory`, `thumbnailURL`, `removeThumbnail`), `ReadingRepository.swift` (`ReadingRepositoryError.emptyDocumentTitle`, `renameDocument`, and thumbnail cleanup in `deleteDocument`), and `ReadingStateStore.swift` (`lastOpenedDate`, `pdfPageCount`, `BookshelfDisplayStyle`, `BookshelfSortOrder`, `removeDocumentState`).
- Added Swift-6-safe `Sources/NativeSpeakerApp/CoverThumbnailService.swift` rendering PDF page-1 and ImageIO 480px downsampled image thumbnails on detached background tasks returning `Sendable` PNG `Data` with disk caching under `Thumbnails/` and `@MainActor` `NSCache`, plus `onPageCountResolved` in `PDFKitReadingView.swift` and `ReaderPane.swift`.
- Extended `ReaderViewModel.swift` with `AppSurface` (cold start into last-read document, or Bookshelf when empty), `openBookshelf`, `openReader`, `toggleBookshelf`, `openDocumentFromBookshelf`, `openDocumentForFavoritesReview` (联动 expanding sidebar favorites and exiting Explain Focus), `renameDocument`, multi-file `importFiles` with scene-aware landing and `importProgressText`, and state/thumbnail cleanup in `deleteDocument`.
- Added `Sources/NativeSpeakerApp/BookshelfView.swift` (Grid & List views, `1.5pt` teal `Reading` highlight without a redundant top banner, concentric `10pt` covers with 1px pure black/white outlines, editorial paper text covers, separate `★ N` review pill, `.onDrop(of: [.fileURL])` multi-file drop, inline-validated `RenameDocumentSheet`, confirmed delete, and empty states) and wired `Cmd + 0` + toolbar navigation in `NativeSpeakerReaderApp.swift` and `ContentView.swift`.
- Bumped `Scripts/package-macos-app.sh` to `0.42.0` build `42` and added 6 mock-isolated TDD checks in `NativeSpeakerCoreChecks`.
- Review pass (`r84-dedicated-bookshelf-review`): bounded `BookshelfExcerpt.make` to the leading text prefix (`max(maxLength * 8, 1200)`) so typing in Bookshelf Search never splits full-length novels on the main thread; kept the grid card's `⋯` `Menu` permanently mounted with opacity toggle (preventing macOS popup dismissal when hover drops); scoped hover scale/elevation shadow to `coverContainer` so card titles stay crisp on Retina displays.

User value:

- Users can browse their reading library visually with real PDF/screenshot covers, reading progress, format filters, live search, and 4 sort modes without cluttering the three-column Reader workspace.
- Clicking `★ N` on a book card jumps straight to that book with its sidebar favorites expanded for review, and drag-and-drop or multi-file import populates the shelf smoothly with inline progress.

Verification:

- `swift build`
- `swift run NativeSpeakerCoreChecks`
- `swift run NativeSpeakerExplainQualityChecks`
- `swift run NativeSpeakerSmokeTests`
- `Scripts/verify-round.sh --no-ai-validation`
- `NSR_CREATE_DESKTOP_ALIAS=1 Scripts/package-macos-app.sh`
- `codesign --verify --deep --strict "dist/MurMur Reader.app"`

Reusable lesson:

- Keep non-`Sendable` `NSImage` strictly inside `@MainActor` (transferring only `Sendable` PNG `Data` across `Task.detached` boundaries), and constrain `.aspectRatio(contentMode: .fill)` covers inside an explicit `aspectRatio(0.75)` + `GeometryReader` overlay so top-aligned screenshots never overflow grid cell bounds.

## R83 - Sidebar Book-Grouped Favorites, PDF Page Context & Dual-Mode App Updater

Date: 2026-12-09

Tag: `r83-sidebar-pdf-updater`

Purpose: unify the left sidebar into a calm book-grouped tree with collapsible Favorites, scope PDF selection context extraction to the active page window so repeated phrases do not pull earlier-page context, and add a zero-dependency dual-mode App Updater (local Git one-click rebuild/relaunch + GitHub Releases fallback) at `0.41.0` build `41`.

Implemented:

- Extended `ReadingStateStore.swift` to persist expanded sidebar book IDs and `Removed Sources` expansion state in `UserDefaults`, and redesigned `LibrarySidebar.swift` + `ReaderViewModel.swift` into a single book-grouped tree with independent `★ N` disclosure pills, `Collapse All`, conditional `Removed Sources` for orphaned favorites, and value-bound `.contextMenu` / `.swipeActions` deletion (removing index-based `.onDelete`).
- Added `localContextText` overload to `PDFSelectionPayloadBuilder.swift` and updated `PDFKitReadingView.swift` + `ReaderPane.swift` to emit `PDFSelectionSnapshot` with exact `pageIndex` and adjacent-page `pageContextWindow` while preserving full-document fallback.
- Created `Sources/NativeSpeakerCore/AppUpdater.swift` (`SemanticVersion`, `AppUpdateEnvironment`, `ProcessCommandRunner` with GUI `PATH` + deadlock-safe concurrent pipe draining, `LocalGitUpdater` with dirty-tree guard and build-before-package safety, `GitHubReleaseUpdater` with 200/404 handling, `UpdatePreferencesStore` with 24h cooldown, and `AppUpdateService`).
- Added `Sources/NativeSpeakerApp/UpdateSheet.swift`, `DetachedAppRelauncher` (positional `$1`/`$2` arguments), `Check for Updates...` menu command in `NativeSpeakerReaderApp.swift`, unobtrusive toolbar `Update` pill + silent non-demo startup check in `ContentView.swift`, and `Section("Updates")` + public update-check privacy line in `SettingsSheet.swift`.
- Added executable `Scripts/update-local.sh`, bumped `Scripts/package-macos-app.sh` to `0.41.0` build `41`, and added 9 mock-isolated TDD checks in `NativeSpeakerCoreChecks`.
- Review pass (`r83-sidebar-pdf-updater-review`): chained `SettingsSheet` -> `UpdateSheet` through `.sheet(..., onDismiss:)` so macOS never drops the update sheet transition; tightened `hasAnyExpandedSidebarFavorites` so `Collapse All` hides when a book's last favorite is removed; pre-grouped sidebar favorites in O(H); updated `latestUpdateCheckResult` on `.alreadyUpToDate`; hardened `DetachedAppRelauncher` with `trap '' HUP` + `sleep 0.2`; added 1-retry xattr cleanup around `codesign` in `Scripts/package-macos-app.sh`.

User value:

- Favorites stay neatly collapsed inside each book without crowding the Library sidebar, and clicking `★ N` expands/collapses favorites without switching the active book.
- PDF explanations on later pages stay grounded in the selected page's surrounding dialogue even when common phrases appeared earlier in the book.
- Local Git testers can check for updates from the app menu or Settings and run one-click `Update & Relaunch` (or `Scripts/update-local.sh`), while standalone zip testers get GitHub Releases check and link.

Verification:

- `swift build`
- `swift run NativeSpeakerCoreChecks`
- `swift run NativeSpeakerExplainQualityChecks`
- `swift run NativeSpeakerSmokeTests`
- `Scripts/verify-round.sh --no-ai-validation`
- `bash -n Scripts/update-local.sh`
- `NSR_CREATE_DESKTOP_ALIAS=1 Scripts/package-macos-app.sh`
- `codesign --verify --deep --strict "dist/MurMur Reader.app"`

Reusable lesson:

- Never interpolate file paths into `/bin/sh -c` strings for detached relaunchers (always pass PID and path via positional `$1`/`$2`), always drain `stdout`/`stderr` pipes concurrently before `Process` completion so >64KB `swift build` output cannot deadlock, and keep `ProcessCommandRunner` GUI-safe by enriching `PATH` for Finder-launched bundles.

## R82 - Trust & Safety Hotfix

Date: 2026-12-09

Tag: `r82-trust-safety-hotfix`

Purpose: fix four P0 trust/safety defects (per-preset Keychain isolation, Settings draft rollback and empty-Custom Remove fix, TextView callback rebinding and scroll restore, and document delete confirmation) plus two zero-UI-risk stability fixes (`explainSelectionAsync` concurrency/stale-doc guard and `ReadingDocument.textMetrics` caching), while adopting a lightweight doc cadence and removing hardcoded local user paths.

Implemented:

- Added `KeychainStoring` protocol and `NativeSpeakerKeychainAccount.apiKeyAccount(forPresetID:)` in `KeychainStore.swift`.
- Created `ProviderAPIKeyStore.swift` with per-preset Keychain routing (`api-key.<presetID>`), whitespace key rejection, and safe one-time legacy `openai-api-key` migration (target write before legacy delete).
- Updated `NativeSpeakerAIValidation` to resolve active preset before reading the per-preset Keychain slot.
- Split active vs. draft provider state in `ReaderViewModel.swift` and `SettingsSheet.swift` so switching presets or cancelling/Esc restores active settings, validation errors stay visible inline inside `SettingsSheet` instead of hiding behind the sheet, and `Remove` deletes only the selected preset's key without validating unfinished Custom fields.
- Updated `SelectableReadingTextView.swift` and `ReaderPane.swift` to track `documentID`, rebind Coordinator callbacks, restore per-document scroll fraction without overriding `TextRevealRequest` (including initial PDF-to-Text Favorite mounts), and coalesce scroll writes.
- Added confirmation dialogs for document deletion in `ReaderPane.swift` and `LibrarySidebar.swift` (via header Delete, swipe/delete, and context menu) and aligned active `DocumentRow` highlight with `FavoriteSidebarRow`.
- Added concurrent-trigger and stale-document guards to `explainSelectionAsync()`, cached `ReadingDocument.textMetrics` in `Models.swift` without altering JSON keys, and updated Settings tooltip copy in `ContentView.swift`.
- Added 6 TDD checks in `NativeSpeakerCoreChecks` using `InMemoryKeychainStore`, adopted lightweight round docs in `AGENTS.md`/`LOOP.md`/`STATE.md`, and removed hardcoded local home paths from `STATE.md` and `Docs/dashboard.html`.

User value:

- API keys for OpenAI, DeepSeek, Kimi, MiniMax, GLM, and Custom no longer overwrite or leak into each other.
- Cancelling Settings or removing a key on an incomplete Custom setup works predictably without data loss or false errors.
- Switching between text documents preserves independent scroll positions and selection callbacks, and deleting a document requires confirmation.

Verification:

- `swift build`
- `swift run NativeSpeakerCoreChecks`
- `swift run NativeSpeakerExplainQualityChecks`
- `swift run NativeSpeakerSmokeTests`
- `Scripts/verify-round.sh --no-ai-validation`
- `NSR_CREATE_DESKTOP_ALIAS=1 Scripts/package-macos-app.sh`
- `codesign --verify --deep --strict "dist/MurMur Reader.app"`

Reusable lesson:

- Keep Settings draft state strictly isolated from live client state, route Keychain secrets per preset ID with an injectable `KeychainStoring` protocol for in-memory tests, and always rebind `NSViewRepresentable` Coordinator closures in `updateNSView`.

## R81 - Technical Tester Quickstart

Date: 2026-06-18

Tag: `r81-technical-tester-quickstart`

Purpose: respond to the first tester's pre-install feedback by adding a GitHub + CLI/agent-first path.

Implemented:

- Added `Docs/technical-tester-quickstart.md` with clone, verify, package, and open commands.
- Added an agent prompt that helps a tester use Claude/Codex without exposing API keys, `.env`, Keychain values, private documents, or sensitive screenshots.
- Added a structured feedback format covering install/open, Settings/API key, Demo, real text/PDF Explain, History/Favorites, UI/interaction, performance, and privacy concerns.
- Updated README, friend beta guide, and handoff message so technical testers can use GitHub + command line as the preferred route, while the manual zip remains available as a fallback.
- Made no app feature, bundle id, Keychain, storage, provider, or network changes.

User value:

- The first engineer tester no longer needs to start from a manual zip.
- Testing can be agent-assisted and reproducible with commands the project already trusts.
- Feedback can arrive categorized enough to become an actionable R82 triage instead of scattered chat notes.

Verification:

- `swift build`
- `swift run NativeSpeakerCoreChecks`
- `Scripts/verify-round.sh --no-ai-validation`
- `NSR_CREATE_DESKTOP_ALIAS=1 Scripts/package-macos-app.sh`
- First package attempt hit the known local File Provider/xattr issue; clearing bundle xattrs and rerunning the same command succeeded.

Reusable lesson:

- For technical testers, GitHub + CLI/agent setup is often a better beta entry than a binary attachment. Keep GUI installation for ordinary users, but let engineers test through reproducible commands.

## R80 - Friend Beta Package Prep

Date: 2026-06-17

Tag: `r80-friend-beta-package-prep`

Purpose: prepare the first manual friend beta handoff for a technical macOS tester with their own provider API key.

Implemented:

- Added `Docs/friend-beta-handoff-message.md`, a short copy/paste message for the tester.
- Updated `Docs/friend-beta-test-guide.md` to reflect the first tester profile: Apple Silicon Mac, macOS 14+, full-stack/front-end background, and their own provider API key.
- Added feedback prompts for live provider setup, Settings trust, first-run flow, and front-end hierarchy/density/copy/interaction critique.
- Produced a local package named `MurMur Reader-0.40.0-friend-beta.1-macos-arm64.zip` for manual handoff.
- Kept the zip package in `dist/` only; the binary package is not committed.
- Made no app feature, bundle id, Keychain, storage, provider, or network changes.

User value:

- The first friend tester can receive a concise, honest package and know exactly what to test.
- The handoff separates private testing from public distribution while still allowing real API-key testing.
- Feedback can include both ordinary first-run friction and professional UI/interaction critique.

Verification:

- Local app bundle rebuilt.
- Zip package contents inspected.
- App version, minimum macOS, architecture, and ad-hoc signing posture checked.
- `swift build`
- `swift run NativeSpeakerCoreChecks`
- `Scripts/verify-round.sh --no-ai-validation`
- `NSR_CREATE_DESKTOP_ALIAS=1 Scripts/package-macos-app.sh`

Reusable lesson:

- For a technical first tester, send a short handoff message plus a structured guide. Let them test live provider setup with their own key, but keep privacy and unsupported-platform boundaries explicit.

## R79 - Friend Beta Readiness Audit

Date: 2026-06-17

Tag: `r79-friend-beta-readiness-audit`

Purpose: define the first small macOS friend beta boundary before extracting reusable loop or skills.

Implemented:

- Added `Docs/friend-beta-test-guide.md` for the first trusted macOS tester.
- Recorded the current release posture as private friend beta planning, not public release.
- Defined the current verified tester target as macOS 14+ on Apple Silicon.
- Clarified that iOS/iPadOS remains a later validation path and Windows is out of scope for the current SwiftUI/PDFKit/Vision/Keychain architecture.
- Updated README with platform status, local version, friend beta scope, and public-distribution gaps.
- Updated project memory so release/platform readiness outranks reusable loop/skills extraction for the next step.
- Kept Developer ID signing, notarization, DMG/zip release automation, automatic updates, Intel Mac validation, Mac App Store distribution, and public direct download deferred.
- Made no app feature, bundle id, Keychain, storage, or network changes.

User value:

- The first external tester can be guided without pretending the app is a public stable release.
- The project now distinguishes local stability from public distribution readiness.
- Friend feedback can focus on installation, first-run clarity, Settings trust, and the reading-learning loop.

Verification:

- Apple platform distribution guidance reviewed: outside-Mac-App-Store distribution should move toward Developer ID signing and notarization before broad sharing.
- Local project state, package platform declarations, app bundle version, and ad-hoc signing posture reviewed.
- `swift build`
- `swift run NativeSpeakerCoreChecks`
- `Scripts/verify-round.sh --no-ai-validation`
- `NSR_CREATE_DESKTOP_ALIAS=1 Scripts/package-macos-app.sh`

Reusable lesson:

- A small friend beta is not a public launch. Define tester count, supported OS/architecture, install caveats, privacy boundaries, and feedback goals before optimizing packaging or extracting process skills.

## R78 - Settings Information Hierarchy App Check

Date: 2026-06-17

Tag: `r78-settings-hierarchy-app-check`

Purpose: confirm the Settings information hierarchy before moving from polish rounds toward reusable loop and skills extraction prep.

Implemented:

- Recorded the user-confirmed real App review that the Settings function and layout now feel strong after the step-by-step provider setup work.
- Re-read `SettingsSheet.swift` and confirmed the screen remains preset-first and user-facing: AI status appears first, provider presets are the primary path, advanced connection details are disclosed separately, API key handling is replacement-only, and Privacy notes stay visible.
- Confirmed provider summary, `Check Connection`, diagnostics, and API key replace/keep/remove states do not need more front-end polish right now.
- Reviewed the decision against the Product Design Gate and local `frontend-skill`: Settings supports orientation, status, action, recovery, and safety without becoming a raw technical form.
- Decided not to install additional GitHub SwiftUI/design skills for this round. The current experience is already user-approved; external skills remain candidates only for future unfamiliar SwiftUI/platform design work.
- Made no SwiftUI source changes.

User value:

- The provider setup surface now has recorded real App evidence that it feels clear and safe.
- The app avoids unnecessary Settings churn after the user-visible experience already works well.
- The next product step can shift from surface polish to reusable process/skill extraction planning.

Verification:

- User real App Settings pass.
- Codex source/design review of `SettingsSheet.swift`.
- Product Design Gate.
- Local `frontend-skill` review.
- `swift build`
- `swift run NativeSpeakerCoreChecks`
- `Scripts/verify-round.sh --no-ai-validation`
- `NSR_CREATE_DESKTOP_ALIAS=1 Scripts/package-macos-app.sh`

Reusable lesson:

- Settings polish is complete when ordinary users can understand status, choose a preset, manage secrets safely, validate the connection, and recover from errors without reading a provider configuration manual.

## R77 - History Detail Typography App Check

Date: 2026-06-17

Tag: `r77-history-detail-typography-app-check`

Purpose: confirm the saved-explanation reading typography in Balanced and Explain Focus before moving on to Settings.

Implemented:

- Recorded the user-confirmed real App review that Balanced mode feels comfortable for `Selected`, `中文精讲`, `语法解析`, `场景与语气`, `可复用表达`, and `自然表达提示`.
- Recorded the user-confirmed real App review that Explain Focus also keeps the same saved explanation readable, with a calm column width and good section rhythm.
- Reviewed the screenshots with the Product Design Gate and local `frontend-skill`: the quote block, section spacing, bullet rhythm, phrase list, and action header all support review without extra chrome.
- Decided not to install additional GitHub SwiftUI/design skills for this round because the current design question is already resolved by real App evidence and local design gates.
- Did not commit screenshots because the visible App state includes imported PDF text.
- Made no SwiftUI source changes.

User value:

- The saved explanation review surface now has recorded real App evidence instead of relying on implementation intent.
- The app avoids unnecessary typography churn after the user-visible experience already feels comfortable.
- The next product risk is clearer: Settings hierarchy can be reviewed without reopening the History Detail typography question.

Verification:

- User real App visual pass in Balanced.
- User real App visual pass in Explain Focus.
- Codex screenshot/design review using Product Design Gate and local `frontend-skill`.
- `swift build`
- `swift run NativeSpeakerCoreChecks`
- `Scripts/verify-round.sh --no-ai-validation`
- `NSR_CREATE_DESKTOP_ALIAS=1 Scripts/package-macos-app.sh`

Reusable lesson:

- A typography pass is complete when real reading feels calm across the target layouts. Do not keep tuning line spacing, cards, or accents just because more micro-options exist.

## R76 - History Pagination Label Polish

Date: 2026-06-17

Tag: `r76-history-pagination-label-polish`

Purpose: remove the decorative number symbol from the History Page menu trigger after the long-History manual pass.

Implemented:

- Changed the History pagination menu trigger from an icon-and-text `Label` to plain text, so it reads `Page X / Y` instead of showing a leading number symbol.
- Kept the previous/next buttons, Page menu items, page count logic, disabled boundary states, and total count unchanged.
- Recorded the user-confirmed long-History manual pass: pagination appears, page jumps work, previous/next works, Current Document and All/Favorites filters work, left-sidebar Favorites open History Detail, `Viewing in Explain` appears, source switching and `Back to Current` work, and delete confirmation is clear without scrambling the list.
- Did not commit screenshots because the visible App state includes imported PDF text.

User value:

- The pagination control looks calmer and less technical while keeping the same discoverable page-jump workflow.
- The long-History review path now has real desktop evidence behind it, including filters, favorites, and deletion.
- The right Explain panel keeps enough control for review without adding visual noise.

Verification:

- User real App manual pass with screenshot evidence.
- `swift build`
- `swift run NativeSpeakerCoreChecks`
- `Scripts/verify-round.sh --no-ai-validation`
- `NSR_CREATE_DESKTOP_ALIAS=1 Scripts/package-macos-app.sh`
- Desktop App visual check after packaging.

Reusable lesson:

- Icons inside compact controls should earn their space. If the text already explains the control, removing a generic symbol can make the UI feel more native and less cluttered.

## R75 - Button Toast Header Polish Check

Date: 2026-06-17

Tag: `r75-button-toast-header-polish-check`

Purpose: verify the remaining button feedback, toast/status messages, and History Detail header polish after the R74 layout pass.

Implemented:

- Recorded the user-confirmed impression that the current button and status experience feels good.
- Inspected the real desktop App in Balanced layout: disabled `Explain Selection`, History scope copy, `Favorite` badges, row action icons, and left Favorites remained readable without crowding.
- Re-read the relevant SwiftUI paths for `Back to Current`, Favorite/Favorited, History row favorite/delete buttons, disabled Explain state, and bottom toast styling.
- Confirmed the History Detail header still uses deterministic `HistoryHeaderActionsLayout` with non-compressing labels, not `ViewThatFits`.
- Kept screenshots out of the repository because the real App view included imported PDF text.
- Made no SwiftUI source changes because the current UI already fits MurMur Reader's quiet review style.

User value:

- The app avoids another visual churn pass when the current experience is already calm.
- Buttons, badges, and toast feedback now have a recorded real-App/source review before the next feature round.
- Future work can move to narrower product risks instead of reopening the same History/Favorites density question.

Verification:

- User real App feedback.
- Codex desktop screenshot inspection.
- Source review of `ExplanationPanel.swift`, `ContentView.swift`, `ReaderViewModel.swift`, and `LibrarySidebar.swift`.
- `swift build`
- `swift run NativeSpeakerCoreChecks`
- `Scripts/verify-round.sh --no-ai-validation`
- `NSR_CREATE_DESKTOP_ALIAS=1 Scripts/package-macos-app.sh`

Reusable lesson:

- When a visual polish candidate already passes the Product Design Gate, the best change can be documentation: preserve the evidence, do not add more chrome, and spend the next round on a higher-value risk.

## R74 - Reader Explain Polish App Check

Date: 2026-06-17

Tag: `r74-reader-explain-polish-app-check`

Purpose: confirm the R73 History/Favorites review polish in the real desktop App before continuing to more UI changes.

Implemented:

- Recorded user-confirmed visual review across Balanced, Reading Focus, and Explain Focus.
- Confirmed the History scope text, `Favorite` / `Viewing` badges, pagination area, and narrow Explain widths do not feel crowded.
- Performed an additional desktop screenshot inspection of the current app state; scope copy, counts, and `Favorite` badges were readable and visually restrained.
- Did not commit screenshots because the visible app content includes imported PDF text.

User value:

- The app avoids unnecessary UI churn: the R73 polish is confirmed before moving on.
- The History/Favorites review area now has real desktop evidence behind its current density and status hierarchy.
- The next polish target is narrower: button feedback, toast/status messages, and History Detail header fit.

Verification:

- User real App visual pass.
- Codex desktop screenshot inspection.
- `swift build`
- `swift run NativeSpeakerCoreChecks`
- `Scripts/verify-round.sh --no-ai-validation`
- `NSR_CREATE_DESKTOP_ALIAS=1 Scripts/package-macos-app.sh`

Reusable lesson:

- For visual polish, a pass confirmation is sometimes the right output. If the real app already feels calm and readable, record the evidence and move to the next smallest risk instead of layering on more UI.

## R73 - Reader Explain Review Polish

Date: 2026-06-17

Tag: `r73-reader-explain-review-polish`

Purpose: make the right-side History/Favorites review area calmer and easier to scan after the PDF manual gate was confirmed.

Implemented:

- Tightened the History header so it describes the active scope: all saved explanations, favorites across documents, or current document only.
- Shortened the current-document toggle copy and kept the count visible as `here` plus available entries.
- Replaced inline `Favorite` / `Viewing` metadata labels in History rows with compact status badges.
- Kept the existing History, Favorites, source-anchor, pagination, delete, and favorite toggle behavior unchanged.

User value:

- The review surface is denser without feeling busier.
- Users can see at a glance which history item is favorited and which one is currently open in Explain.
- The current-document filter is easier to understand while staying consistent with MurMur Reader's quiet app style.

Verification:

- `swift build`
- `swift run NativeSpeakerCoreChecks`
- `Scripts/verify-round.sh --no-ai-validation`
- `NSR_CREATE_DESKTOP_ALIAS=1 Scripts/package-macos-app.sh`

Reusable lesson:

- For app polish rounds, prefer copy and status hierarchy improvements before adding new controls or visual weight. Small badges and short scope text can improve scanning without changing the workflow.

## R72 - PDF Manual Gate Confirmed

Date: 2026-06-17

Tag: `r72-pdf-manual-gate-confirmed`

Purpose: close the remaining real desktop PDF manual gate after the R70 regression probe and R71 page hints.

Implemented:

- Recorded user-confirmed real App testing for the imported Revolutionary Road PDF.
- Confirmed PDF mouse selections show `PDF Selection Ready` in the Reader header and Explain selection card.
- Confirmed the known PDF text-layer artifacts clean correctly in Selected text: multi-line longshoreman selection removes the standalone `a`, `T’m` cleans to `I’m`, and `IT mean` cleans to `I mean`.
- Confirmed Explain/Favorite/History saved-page return and `Back to Current` work smoothly in the real App.
- Confirmed accidental `Command + A` / large selection shows `Selection Too Large` instead of filling the Explain panel with the PDF text.
- Did not commit the user screenshots because they contain book page text; this log records only behavior-level evidence.

User value:

- The riskiest PDF reading loop is now verified end to end in the real desktop App, not only by harnesses.
- Users can select messy PDF text, get clean explanation input, save/favorite it, return to the source page, and recover from accidental large selections.
- The project memory now clearly separates harness coverage from confirmed manual App behavior.

Verification:

- User manual App pass with screenshot evidence.
- `swift run NativeSpeakerPDFRegression`
- `swift build`
- `swift run NativeSpeakerCoreChecks`
- `Scripts/verify-round.sh --no-ai-validation`
- `NSR_CREATE_DESKTOP_ALIAS=1 Scripts/package-macos-app.sh`

Reusable lesson:

- Real App screenshots are valuable verification evidence, but do not commit them when they contain copyrighted or private reading content. Record behavior-level facts and keep the exact text-layer regressions in local harnesses.

## R71 - PDF Manual Gate Page Hints

Date: 2026-06-16

Tag: `r71-pdf-manual-gate-page-hints`

Purpose: reduce friction for the remaining real desktop PDF mouse-selection gate without pretending local automation can replace PDFKit gesture testing.

Implemented:

- Added privacy-preserving page hints to `NativeSpeakerPDFRegression` for the first quoted `T said`, quoted `IT mean`, and multi-line longshoreman matches.
- Kept the probe output limited to filename, counts, page numbers, and pass/fail status; it still does not print PDF text.
- Confirmed coordinate-level synthetic dragging was not reliable enough to count as a real PDFKit mouse-selection check.
- Updated project memory so the next manual pass starts from the probe's page hints.

User value:

- The real App check is faster because the known artifact passages can be found by page number instead of by hunting through a long PDF.
- The privacy boundary stays intact: no book text is added to logs, docs, or repository fixtures.
- The remaining manual requirement is honest and specific: mouse selection, visible `PDF Selection Ready`, Explain/Favorite/History, saved-page return, and `Command + A` behavior.

Verification:

- `swift run NativeSpeakerPDFRegression`
- `swift build`
- `swift run NativeSpeakerCoreChecks`
- `Scripts/verify-round.sh --no-ai-validation`
- `NSR_CREATE_DESKTOP_ALIAS=1 Scripts/package-macos-app.sh`

Reusable lesson:

- For macOS PDFKit gesture behavior, do not count coordinate-level synthetic dragging as proof unless the selected state visibly changes. Improve the manual gate with exact locator hints instead of introducing brittle UI automation.

## R70 - Real PDF Regression Spot Check

Date: 2026-06-16

Tag: `r70-real-pdf-regression-spot-check`

Purpose: run the local real-PDF regression probe before final polish, without printing or committing user PDF text.

Implemented:

- Ran `swift run NativeSpeakerPDFRegression` against the local imported Revolutionary Road sample.
- Confirmed the probe found the expected text-layer patterns: quoted `T said`, quoted `IT mean`, the multi-line longshoreman artifact, and ordinary leading `a` negative cases.
- Confirmed the probe passed cleanup/context checks and full-document `Selection Too Large` guard.
- Updated project memory to keep mouse selection and `Command + A` as explicit manual app gates.

User value:

- The highest-risk real PDF text-layer cleanup path is checked against an actual imported PDF, not only synthetic fixtures.
- The probe reports counts and pass/fail status without exposing book text.
- The remaining manual work is clear: real mouse selection, Explain/History/Favorite flow, and oversize selection behavior in the app.

Verification:

- `swift run NativeSpeakerPDFRegression`
- `swift build`
- `swift run NativeSpeakerCoreChecks`
- `Scripts/verify-round.sh --no-ai-validation`
- `NSR_CREATE_DESKTOP_ALIAS=1 Scripts/package-macos-app.sh`

Reusable lesson:

- Real PDF regression should stay sample-aware and privacy-preserving. Use counts and pass/fail status for automation, then keep UI gestures such as mouse selection and `Command + A` as manual gates.

## R69 - Favorites Navigation Pass

Date: 2026-06-16

Tag: `r69-favorites-navigation-pass`

Purpose: tighten the Favorites review path after the History Detail visual polish, focusing on the data foundation for sidebar Favorites and the real app handoff checklist.

Implemented:

- Re-reviewed the existing Favorites sidebar path: favorite rows open `History Detail`, set the selected favorite state, prefer the Favorites filter, and switch to the source document when available.
- Added a CoreChecks regression that favorite toggles update the in-memory history item and persist across repository reloads.
- Documented Favorites as left-sidebar review shortcuts in README.
- Updated handoff docs and the manual smoke checklist for the next real app Favorites navigation pass.

User value:

- The left sidebar Favorites section is protected by a local regression for persisted favorite state.
- The review loop is clearer: star a saved explanation, open it from Favorites, review it in History Detail, then return to current work.
- Future manual app checks have a focused Favorites navigation script instead of mixing this with broader layout polish.

Verification:

- `swift run NativeSpeakerCoreChecks`
- `swift build`
- `Scripts/verify-round.sh --no-ai-validation`
- `NSR_CREATE_DESKTOP_ALIAS=1 Scripts/package-macos-app.sh`

Reusable lesson:

- For UI paths that are mostly already implemented, lock the smallest durable contract first. Favorites navigation depends on persisted favorite state, so a repository-level regression is useful even before adding heavier UI testing.

## R68 - History Detail Reading Typography Pass

Date: 2026-06-16

Tag: `r68-history-detail-reading-typography-pass`

Purpose: improve the saved explanation reading rhythm inside History Detail after the R67 Explain Focus layout pass.

Implemented:

- Changed the saved `Selected` text into a quiet quote block with a subtle accent rule.
- Added a History Detail-specific explanation section style with more comfortable body line spacing.
- Rendered `场景与语气` as a compact bullet list when saved as newline-separated review points.
- Rendered `可复用表达` as short review lines instead of a dense paragraph.
- Kept the existing History data model, source-anchor behavior, header actions, and deterministic button layout unchanged.

User value:

- Saved explanations now scan more like review notes and less like raw text output.
- The original English selection is visually distinct from the Chinese explanation.
- Reusable phrases are easier to pick out during review without adding noisy chips or new controls.

Verification:

- `swift build`
- `swift run NativeSpeakerCoreChecks`
- `Scripts/verify-round.sh --no-ai-validation`
- `NSR_CREATE_DESKTOP_ALIAS=1 Scripts/package-macos-app.sh`

Reusable lesson:

- Once the workspace hierarchy is right, small typography choices carry a lot of perceived quality. For reading tools, quote treatment, line spacing, and list rhythm can improve polish more than additional chrome.

## R67 - Explain Focus / History Detail Hierarchy Pass

Date: 2026-06-16

Tag: `r67-explain-focus-history-detail-hierarchy-pass`

Purpose: make History Detail review feel calm in Explain Focus and remove the confusing empty-selection scaffolding above saved explanations.

Implemented:

- Constrained the Explain panel scroll content to a readable maximum width so Explain Focus no longer stretches long History Detail prose across the full window.
- Treated an open `History Detail` as a review state: empty `No Selection`, disabled `Explain Selection`, provider setup guidance, and current-workflow errors no longer sit above the saved explanation.
- Let the History Detail source summary wrap to two lines and added a quiet divider between header/actions and explanation content.
- Recorded the optional GitHub SwiftUI/design skills decision rule in project memory and left installation deferred for larger UI rounds.

User value:

- Explain Focus now behaves more like a focused review surface instead of a full-width form.
- Balanced and wide review layouts show fewer competing visual tasks while a saved explanation is open.
- Future UI rounds have a clearer rule for when external GitHub skills are worth installing.

Verification:

- `swift build`
- `swift run NativeSpeakerCoreChecks`
- `Scripts/verify-round.sh --no-ai-validation`
- `NSR_CREATE_DESKTOP_ALIAS=1 Scripts/package-macos-app.sh`

Tooling note:

- Checked GitHub candidates on 2026-06-16: `twostraws/SwiftUI-Agent-Skill`, `AvdLee/SwiftUI-Agent-Skill`, `twostraws/Swift-Agent-Skills`, `vabole/apple-skills`, and `Wholiver/swiftui-design-skill`.
- Treat high star count as a discovery signal, not a decision by itself. Install only when the current round needs broader SwiftUI/design critique, Apple platform guidance, or repeated manual review would slow progress.
- No external skill was installed this round because the fix was a narrow hierarchy/layout pass.

Reusable lesson:

- In review states, remove current-task scaffolding before adding more decoration. A quieter hierarchy often comes from hiding the wrong affordance, not styling it harder.

## R66 - History Detail Button Truncation Hotfix

Date: 2026-06-16

Tag: `r66-history-detail-button-truncation-hotfix`

Purpose: fix the remaining `Back to Current` truncation shown in Reading Focus after R65.

Implemented:

- Kept the R65 deterministic History Detail header layout.
- Made the `Back to Current` and Favorite/Favorited button labels single-line and horizontally fixed-size.
- Applied fixed horizontal sizing to the bordered buttons themselves so the layout measures full button labels instead of a compressed `Back to...` variant.
- Updated the manual smoke check to require full `Back to Current` text, not an ellipsis.

User value:

- Readers in Reading Focus can still clearly see how to return from History Detail to the current explanation.
- The History Detail action group remains quiet and compact, but no longer hides the key action.

Verification:

- `swift build`
- `swift run NativeSpeakerCoreChecks`
- `Scripts/verify-round.sh --no-ai-validation`
- `NSR_CREATE_DESKTOP_ALIAS=1 Scripts/package-macos-app.sh`

Reusable lesson:

- The R65 direction was right, but SwiftUI bordered buttons can still advertise or accept a compressed text width. Protect critical action labels at the label/button level before using layout measurement.

## R65 - History Detail Header Fit Pass

Date: 2026-06-16

Tag: `r65-history-detail-header-fit-pass`

Purpose: finish the History Detail header fit pass with a deterministic layout so `Back to Current` stays readable in narrow Explain columns.

Implemented:

- Replaced the unreliable `ViewThatFits` wrapper around bordered header buttons with a small custom SwiftUI `Layout`.
- Kept the clearer header structure: title, timestamp, and source summary on top; `Back to Current` and Favorite/Favorited grouped below.
- The action group measures button intrinsic sizes, keeps actions side by side when space allows, and stacks them vertically before the return action can truncate.
- Preserved the existing `Back to Current` behavior and favorite toggle behavior.

User value:

- Users reviewing saved explanations can always see the return action clearly, even after narrowing the Explain column.
- The two History Detail actions still read as a quiet, related group instead of competing with the title/source metadata.

Verification:

- `swift build`
- `swift run NativeSpeakerCoreChecks`
- `Scripts/verify-round.sh --no-ai-validation`
- Attempted local visual check with `NSR_DEMO=1 swift run NativeSpeakerApp`; the process launched but exposed no capturable window in this environment, so real click-through UI confirmation remains a manual app check.

Reusable lesson:

- `ViewThatFits` can misjudge macOS bordered buttons in constrained SwiftUI headers. For small fixed action groups, measuring intrinsic sizes in a custom `Layout` gives a more predictable fit decision.

## R64 - PDF Source Anchor Page Jump

Date: 2026-06-16

Tag: `r64-pdf-source-anchor-page-jump`

Purpose: implement PDF page-level source anchors so new PDF Favorites and History items can return readers to the original page.

Implemented:

- Added `SourceAnchor.pdfPage(pageIndex:selectedText:)` factory method using the existing `PDFSourcePage` model and `.pdfPageSearch` enum case.
- Captured the selection page index in `ReaderPane` when PDF text is selected, passing it as a source anchor to `updateSelection`.
- Added `PDFPageRevealRequest` state and handling in `openHistoryItem` for `.pdfPageSearch` anchors.
- Added `revealPage` method in `PDFKitReadingView.Coordinator` with UUID-based deduplication to allow repeated jumps to the same page.
- Updated both macOS and iOS `PDFKitReadingView` to accept and execute page reveal requests.
- Old History records without anchors remain compatible.

User value:

- Newly saved PDF favorites now return to the page where the selection happened, not the last-read page.
- Repeated clicks on the same Favorite reliably jump back each time.
- No misleading page-internal highlight is promised.

Verification:

- `swift build`
- `swift run NativeSpeakerCoreChecks` (including new PDF anchor round-trip check)
- `Scripts/verify-round.sh --no-ai-validation`
- Manual app pass: select on later PDF page, explain, favorite, scroll away, click favorite from sidebar and history, confirm page jump works repeatedly.

Reusable lesson:

- Deduplication for reveal requests should use unique IDs (UUID per request), not the target value (page index). Using the target value prevents repeated navigation to the same destination.

## R63 - Text Source Anchor Jump

Date: 2026-06-15

Tag: `r63-text-source-anchor-jump`

Purpose: implement the first source-anchor phase so new Text Favorites and History items can return readers to the original passage.

Implemented:

- Added optional `SourceAnchor` data to new History records with Text character range and a normalized selected-text fingerprint.
- Kept old History JSON compatible by decoding missing `sourceAnchor` as `nil`.
- Added source-anchor validation so stale or out-of-bounds ranges fall back to saved-explanation review instead of jumping incorrectly.
- Extended text selection callbacks to capture the selected `NSRange`.
- Added Reader reveal state in the view model and a macOS text-view reveal path that scrolls to the saved range and briefly highlights it.
- Kept PDF source page/search and Screenshot/OCR coordinates deferred.

User value:

- Newly saved Text favorites now behave like real reading anchors: users can reopen the saved explanation and immediately see where it came from.
- The temporary highlight gives orientation without implying that an old Explain selection is active again.
- Existing History remains safe and usable even without source-location data.

Verification:

- `swift build`
- `swift run NativeSpeakerCoreChecks`
- `Scripts/verify-round.sh --no-ai-validation`

Reusable lesson:

- Source return should be validated against the current document before UI movement. The right fallback is the saved explanation, not a best-guess jump.

## R62 - Source Anchor Design Note

Date: 2026-06-15

Tag: `r62-source-anchor-design-note`

Purpose: decide whether Favorites and History should store source-location data before implementing exact return-to-source behavior.

Implemented:

- Added `Docs/source-anchor-design-note.md` as the phased design note for source anchors.
- Confirmed the current model stores History text, context, document kind, favorite state, and source document ID, but not exact source position.
- Recommended Phase 1 Text anchors with character range, scroll, and temporary highlight.
- Recommended Phase 2 PDF anchors with page index and best-effort search.
- Deferred precise Screenshot/OCR coordinates because OCR geometry is not currently stored.
- Recorded compatibility and verification expectations before changing the data model.

User value:

- Favorites and History can evolve toward "return to the original passage" without over-promising PDF or screenshot precision.
- Old History records stay protected because future anchors should be optional.
- The next implementation round has a smaller, testable first step: Text range anchors.

Verification:

- `git diff --check`
- Dashboard inline script parse
- `Scripts/verify-round.sh --no-ai-validation`

Decision:

- Worth entering implementation, starting with Text range anchors only.
- Do not implement PDF page/search or screenshot coordinates in the first source-anchor implementation round.

## R61 - History Detail Header Fit

Date: 2026-06-15

Tag: `r61-history-detail-header-fit`

Purpose: keep the `Back to Current` action readable in narrower Explain columns after the Favorites navigation polish.

Implemented:

- Replaced the fixed horizontal History Detail header buttons with an adaptive `ViewThatFits` action group.
- Keeps `Back to Current` and `Favorited` side by side when space allows.
- Stacks the actions vertically in narrow right-panel widths instead of truncating `Back to Current`.
- Added a help tooltip for the return action.
- Updated manual smoke test, maintenance log, and state handoff.

User value:

- Users can clearly see how to return from a saved favorite explanation to the current explanation.
- The History Detail header stays polished in normal and narrower Explain layouts.

Verification:

- `swift build`
- `swift run NativeSpeakerCoreChecks`
- `Scripts/verify-round.sh --package --no-ai-validation`

Loop note:

- No new loop rule was added. This is a small Product Design Gate follow-up from manual visual confirmation.

## R60 - Favorites Navigation Polish

Date: 2026-06-14

Tag: `r60-favorites-navigation-polish`

Purpose: turn the left sidebar Favorites section from a passive summary into a useful review navigation entry.

Implemented:

- Added shared history-detail state to the reader view model so Library Favorites and Explain History can open the same saved explanation.
- Made sidebar favorite rows clickable.
- Clicking a favorite switches to its source document when the source still exists.
- The right Explain panel opens the matching `History Detail` and moves the History list to the relevant page/filter.
- Sidebar favorite rows now show the source summary, current viewing state, and a missing-source hint when needed.
- History Detail now shows the saved explanation source summary.

User value:

- Favorites can be used as a real review list instead of a static preview.
- Users can quickly reopen a saved explanation from the left sidebar, even when it came from another PDF, text import, or screenshot.
- The app avoids implying exact PDF jump/highlight support before the history model stores page or coordinate data.

Verification:

- `swift build`
- `swift run NativeSpeakerCoreChecks`
- `Scripts/verify-round.sh --package --no-ai-validation`

Loop note:

- No new loop rule was added. This round applied the Product Design Gate to a discoverability gap found in real use.

## R59 - History Scan Polish

Date: 2026-06-14

Tag: `r59-history-scan-polish`

Purpose: make History easier to scan and make the transition between current explanation and history detail more discoverable.

Implemented:

- Renamed the history detail return action from `Current` to `Back to Current`.
- Added a `Viewing` marker to the selected history row.
- Added a `Favorite` metadata marker for favorited rows.
- Slightly strengthened selected-row typography and accent stroke while reducing idle row border noise.
- Split `HistoryRow` into smaller subviews to keep SwiftUI type-checking reliable.
- Updated manual smoke test, Dashboard, maintenance log, and state handoff.

User value:

- Users can tell which History row is currently open without comparing text manually.
- Returning from `History Detail` to the current explanation is more obvious.
- Favorite state is visible while scanning, not only through the star button.
- The History list stays compact but gives clearer orientation.

Verification:

- `swift build`
- `swift run NativeSpeakerCoreChecks`
- `Scripts/verify-round.sh --package --no-ai-validation`

Loop note:

- No new loop rule was added. This round applied the R58 Product Design Gate to a small UI polish.

## R58 - Agent Entry Rules and Product Design Gate

Date: 2026-06-14

Tag: `r58-agent-entry-design-gate`

Purpose: turn the repo's accumulated operating rules and product design priorities into stable project memory before the next feature round.

Implemented:

- Added `AGENTS.md` as the entry rulebook for future agents and new conversations.
- Updated `LOOP.md` so local context reading starts with `AGENTS.md`.
- Added a `Product Design Gate` to the loop for UI, UX, and workflow rounds.
- Added a `Visual Milestones` policy: Dashboard screenshots are kept for meaningful visual changes, not every round.
- Updated README, Dashboard, maintenance log, and state handoff.

User value:

- Future work starts from the same safety, design, verification, and tooling stance without the user needing to paste a long prompt each time.
- Design quality and interaction logic become explicit round gates, not just implicit taste.
- Dashboard screenshot maintenance becomes useful and sustainable instead of a forced per-round chore.

Verification:

- Dashboard inline script parse
- `git diff --check`
- `Scripts/verify-round.sh --no-ai-validation`

Reusable lesson:

- A project loop should capture product judgment, not only engineering mechanics.
- Screenshots are most valuable as visual milestones; requiring one every round makes the dashboard noisy and harder to maintain.

## R57 - Explain Panel Focus Polish

Date: 2026-06-14

Tag: `r57-explain-panel-focus-polish`

Purpose: reduce Explain panel status clutter after the R56 PDF cleanup was manually confirmed, so the current selection and explain action become the first visual task.

Implemented:

- Hid the large `API Key Saved` card when live provider setup is already ready; the compact top pill still shows the live provider path.
- Kept Demo, Preview, and missing-key guidance visible because those states need user orientation or action.
- Updated the saved-history notice so it says the current explanation is shown below and saved in History, instead of implying the user must look below for the selected history item.
- Updated manual smoke guidance, Dashboard, maintenance log, and state handoff.

User value:

- In normal live reading, the right panel starts with the selected passage instead of a redundant provider status card.
- The primary workflow is clearer: confirm selection, explain it, read the explanation, then review History.
- Saved-state feedback is less ambiguous after an explanation completes.

Verification:

- `swift build`
- `swift run NativeSpeakerCoreChecks`
- `Scripts/verify-round.sh --package --no-ai-validation`

Loop note:

- No new loop rule was added. This is ordinary product polish, not a recurring process failure or verification gap.

Manual confirmation:

- The user confirmed the R56 multi-line PDF selection cleanup no longer shows the standalone `a`.

## R56 - Multiline PDF Leading Glyph Cleanup

Date: 2026-06-14

Tag: `r56-multiline-pdf-leading-glyph-cleanup`

Purpose: remove the standalone `a` artifact when the user selects multiple PDF lines around the longshoreman passage.

What happened:

- The user selected a larger four-line passage around `“What do you do?”`.
- Selected text showed `“What do you do?”`, then a standalone `a`, then cleaned `“I’m a longshoreman.”`.
- Inspecting the real PDF text layer confirmed the raw page text contains `“What do you do?”`, standalone `a`, `“T’m a longshoreman.”`, and `“IT mean really too.”`.

Implemented:

- Extended the standalone `a` cleanup from only the start of the selection to any line start in a multi-line PDF selection.
- Kept the high-confidence boundary: the `a` line is removed only when the next line is a cleaned first-person artifact such as `“I’m...`, `“It...`, or `“I said...`.
- Added a CoreChecks regression for the exact multi-line raw sample.
- Extended `NativeSpeakerPDFRegression` to locate the real longshoreman multi-line artifact in the local PDF text layer and verify payload cleanup.
- Updated README, manual smoke test, Dashboard, maintenance log, and state handoff.

User value:

- Selecting the whole short dialogue no longer leaves a standalone `a` between `“What do you do?”` and `“I’m a longshoreman.”`.
- Surrounding selected lines remain intact, so Explain sees the dialogue context instead of a fragmented one-line sample.
- The cleanup remains narrow and does not remove ordinary `a` lines.

Verification:

- `swift run NativeSpeakerCoreChecks`
- `swift run NativeSpeakerPDFRegression`
- `Scripts/verify-round.sh --package --no-ai-validation`

Reusable lesson:

- In PDFKit text-layer output, artifacts can appear inside a multi-line selection, not only at the first selected line.
- User selection geometry can reveal hidden text-layer artifacts; inspect the extracted page text before blaming hand selection precision.

## R55 - Visual Evidence Verification Note

Date: 2026-06-14

Tag: `r55-visual-evidence-verification-note`

Purpose: record the R54 screenshot misread and turn it into a reusable loop guard before manual retesting continues.

What happened:

- The app screenshot showed Selected text and History still containing `a` followed by `“T’m a longshoreman.”`.
- The first visual pass incorrectly treated the small selected text as if it had already cleaned to `“I’m a longshoreman.”`.
- The resulting initial doc/test wording over-focused on the post-cleanup shape `“I’m...` instead of the raw failing shape `“T’m...`.
- The correction was to trust the user-visible report, inspect the screenshot again, and add exact raw-string regressions.

Root cause:

- Screenshot review caught the UI symptom but was not precise enough for small glyph and curly punctuation differences.
- The verification sample must represent the raw observed string, especially for PDF text-layer cleanup.

Loop update:

- Added a visual evidence guard to `LOOP.md` Exception Protocol.
- Screenshots remain useful, but text-cleanup bugs need exact string samples before a fix is considered verified.

Reusable lesson:

- When the bug depends on one character, quote mark, apostrophe style, or stray line, do not rely on visual recognition alone.
- Convert the observed UI text into the smallest failing string and make that string a regression check.

## R54 - Curly Apostrophe Leading Glyph PDF Hotfix

Date: 2026-06-14

Tag: `r54-curly-apostrophe-leading-glyph-hotfix`

Purpose: repair the manual app sample where PDF selection output remained `a` followed by `“T’m a longshoreman.”`.

Implemented:

- Extended the existing `T'm -> I'm` PDF cleanup rule to also preserve curly apostrophes: `T’m -> I’m`.
- Extended the stray leading `a` PDF cleanup rule to recognize curly quotes and curly apostrophes after the selection has been cleaned.
- Added a CoreChecks regression for the exact manual sample shape: `a` followed by `“T’m a longshoreman.”`.
- Kept the rule scoped to the PDF selection cleanup path and to the high-confidence first-person line boundary.
- Updated README, manual smoke test, Dashboard, maintenance log, and state handoff.

User value:

- Selected text and History no longer show the stray `a` line or `T’m` artifact for the manually tested PDF passage.
- The Explain panel receives cleaner selected text without broad spelling correction.
- The existing negative case for ordinary leading `a` lines remains protected.

Verification:

- `swift run NativeSpeakerCoreChecks`
- `swift run NativeSpeakerPDFRegression`
- `Scripts/verify-round.sh --no-ai-validation`

Reusable lesson:

- PDF text-layer cleanup must account for curly punctuation from real selection output, but only at the same narrow source boundary.
- Screenshot review is useful for spotting UI symptoms, but small glyphs need an exact string regression before calling a PDF cleanup fixed.

## R53 - Local PDF Regression Probe

Date: 2026-06-14

Tag: `r53-local-pdf-regression-probe`

Purpose: add a local real-PDF regression probe for the current imported sample without making user PDF data a repository fixture or default CI requirement.

Implemented:

- Added `NativeSpeakerPDFRegression` as an optional SwiftPM executable.
- The probe reads the first local imported PDF by default, or accepts a PDF path argument.
- It checks known text-layer artifact counts, conservative cleanup, context alignment, ordinary leading `a` negative cases, and full-document Selection Size Guard behavior.
- It prints counts and pass/fail status without printing book text or provider settings.
- Kept the probe out of `Scripts/verify-round.sh` because it depends on local user-imported data.
- Updated README, manual smoke test, Dashboard, maintenance log, and state handoff.

User value:

- Real PDF cleanup can be checked faster before manual app testing.
- The project now has a bridge between sample-driven CoreChecks and full UI smoke testing.
- Local user data stays local; the repository does not gain copyrighted or private PDF fixtures.

Verification:

- `swift run NativeSpeakerPDFRegression`
- `Scripts/verify-round.sh --no-ai-validation`

Exception Protocol note:

- The first probe run failed because the check assumed the cleaned sample would include an opening quote. The real text-layer hit was narrower. The probe was adjusted to check for `I said` / `I mean` cleanup and absence of the raw artifact instead of expanding product cleanup rules.

Reusable lesson:

- Real-sample probes should validate behavior without overfitting exact surrounding punctuation, and they should not become hard gates when they depend on local user data.

## R52 - Loop Exception Protocol

Date: 2026-06-14

Tag: `r52-loop-exception-protocol`

Purpose: record the operating principle that the project loop is a default rhythm, not a rigid rule, and define what to do when evidence falls outside the checklist.

Implemented:

- Added `Exception Protocol` to `LOOP.md`.
- Added `Loop Layers` to separate core loop, harness verification, optional skills, and deferred external tooling.
- Updated `STATE.md` to record the loop stance for future handoffs.
- Updated Dashboard and maintenance log so this decision is backed up in project history.

User value:

- Future rounds keep the benefits of a repeatable process without becoming mechanical.
- Unexpected PDF, UI, Keychain, macOS, provider, or environment behavior has a clear response path: pause, name, inspect, classify, and choose the smallest next action.
- Harness and skills stay useful without becoming mandatory ceremony or premature dependencies.

Verification:

- `Scripts/verify-round.sh --no-ai-validation`

Reusable lesson:

- A useful loop should preserve judgment. Treat harnesses as verification, skills as optional expert help, and exceptions as first-class project knowledge.

## R51 - PDF Selection Context Alignment

Date: 2026-06-14

Tag: `r51-pdf-selection-context-alignment`

Purpose: keep PDF Explain context aligned with the user's actual selected passage after text-layer artifact cleanup.

Implemented:

- Added `PDFSelectionPayloadBuilder` in core.
- The PDF selection path now locates surrounding context with the raw PDFKit selection before cleaning the selected text and context together.
- Kept the existing PDF cleanup rules unchanged; this round does not expand OCR or spelling correction.
- Added a CoreChecks regression where raw `"T said"` cleans to `"I said"` while context still comes from the nearby passage instead of the document prefix.
- Updated README, manual smoke test, Dashboard, maintenance log, and state handoff.

User value:

- Cleaned PDF selections still explain the paragraph the user actually selected.
- Explain prompts avoid accidentally using the beginning of a long PDF as context when cleanup changes the selected phrase.
- The PDF cleanup layer stays conservative while becoming safer in the real reading flow.

Verification:

- `swift build`
- `swift run NativeSpeakerCoreChecks`
- `Scripts/verify-round.sh --no-ai-validation`

Reusable lesson:

- When a cleanup layer changes selected text, use the source text for positioning and the cleaned text for display/prompt content.

## R50 - Loop Documentation Baseline

Date: 2026-06-14

Tag: `r50-loop-documentation-baseline`

Purpose: capture the working development loop as lightweight repo documentation before considering any external loop or harness tooling.

Implemented:

- Added `LOOP.md` as the reusable round process: check state, read context, pick one small target, implement, verify, update docs, commit, tag, and push.
- Added `STATE.md` as the current project handoff snapshot with latest round, launch commands, next candidate tasks, and deferred tooling decisions.
- Updated README and Dashboard so future work can discover the loop files from normal project entry points.
- Kept the loop local and GitHub-synced through normal commits instead of adding automation or external dependencies.

User value:

- Future rounds can start from a clear handoff instead of reconstructing context from memory.
- The development process becomes reusable without making the project heavier.
- Commit/tag rollback points remain the source of truth for each finished round.

Verification:

- `Scripts/verify-round.sh --no-ai-validation`

Reusable lesson:

- Document the loop before automating it. A clear Markdown process is easier to review, adapt, and share than a premature toolchain.

## R49 - PDF Selection Cleanup v2

Date: 2026-06-14

Tag: `r49-pdf-selection-cleanup-v2`

Purpose: extend PDF selection cleanup only for two newly observed real text-layer artifacts: quoted `T said` and a stray leading `a` before a quoted first-person line.

Implemented:

- Added a narrow PDF selection rule for quoted or line-leading `T said` -> `I said`.
- Added a narrow removal rule for a leading standalone `a` only when the next line starts with a quoted first-person artifact such as `"T'm`, `"Tt`, or `"T said`.
- Added CoreChecks for both observed samples.
- Added negative checks so mid-sentence `T said`, ordinary acronym use, and normal leading `a` lines are preserved.
- Updated README, manual smoke test, Dashboard, and maintenance log.

User value:

- Selected text and History look cleaner for the exact PDF artifacts seen during real reading.
- The model no longer has to mentally repair these two extra artifacts before explaining the passage.
- The cleanup remains bounded to PDF selection text and avoids broad spelling or OCR correction.

Verification:

- `swift build`
- `swift run NativeSpeakerCoreChecks`
- `Scripts/verify-round.sh --package`

Reusable lesson:

- Keep PDF text-layer cleanup sample-driven. Add a rule only when the trigger has a clear source boundary and a conservative negative case.

## R48 - Selection Size Guard Hotfix

Date: 2026-06-14

Tag: `r48-selection-size-guard-hotfix`

Purpose: prevent accidental select-all or oversized selections from crashing or overwhelming the Reader / Explain flow.

Implemented:

- Added `SelectionSizeGuard` in core with conservative default limits for selected text.
- The text Reader checks large selection ranges before building context snippets.
- The PDF selection path checks selected text size before PDF cleanup and document context lookup.
- `ReaderViewModel` keeps a final guard before storing any selected text.
- Oversized selections clear the active selection and show an inline `Selection Too Large` message instead of filling the Selection card, prompt, or History.
- The Reader header shows a compact warning state when the oversized-selection guard is active.
- Added CoreChecks for allowed short selections, exact thresholds, character overflow, word overflow, and pre-substring range guarding.

User value:

- A keyboard shortcut mistake such as `Command + A` no longer tries to render or explain an entire PDF or long document.
- The app guides the user back to the intended workflow: select a paragraph or a few sentences.
- Explain prompts and History stay clean because oversized accidental selections are never saved.

Verification:

- `swift build`
- `swift run NativeSpeakerCoreChecks`
- `Scripts/verify-round.sh --package`

Reusable lesson:

- Selection safety belongs at the input boundary and again in the view model. This keeps UI rendering, context lookup, prompt construction, and history persistence protected even if one source emits a surprising selection.

## R47 - PDF Selection Text Cleanup

Date: 2026-06-14

Tag: `r47-pdf-selection-text-cleanup`

Purpose: clean high-confidence PDF text-layer selection artifacts where an initial `I` after an opening quote is returned as `Tt`, `T'm`, or `IT`.

Implemented:

- Added `PDFSelectionTextCleaner` in core.
- The cleaner only runs on the PDF selection path.
- Repairs quoted or line-leading `Tt` to `It`.
- Repairs quoted or line-leading `T'm` to `I'm`.
- Repairs quoted or line-leading `IT` to `I` only before high-confidence first-person verbs such as `mean`, `guess`, `think`, or `should`.
- Cleans both selected text and the context lookup path so Explain prompts, Selected text, and History store the corrected wording.
- Added CoreChecks for the three real observed patterns and for acronym safeguards such as `IT support`.

User value:

- Selected text and History no longer preserve obvious PDF text-layer artifacts in these common quoted `I` cases.
- The model receives cleaner prompts and can focus on explaining the English instead of correcting PDF artifacts.
- The fix stays conservative and avoids broad OCR/spelling correction that could rewrite the author's words.

Verification:

- `swift build`
- `swift run NativeSpeakerCoreChecks`
- `Scripts/verify-round.sh --package`

Reusable lesson:

- Only promote sample-driven PDF cleanup when the pattern repeats and has a safe boundary. Keep correction local to the source that produced the artifact.

## R46 - Reader Explain Interaction Polish

Date: 2026-06-14

Tag: `r46-reader-explain-interaction-polish`

Purpose: make selected-text state clearer between the Reader and Explain panels, especially for PDF selection.

Implemented:

- Explain selection card now shows `Selection Ready` when text is selected.
- PDF selections show `PDF Selection Ready` so users know PDF page text has reached Explain.
- The selection card keeps the selected text, document source, and context summary visible in one place.
- Empty PDF selections now tell users to drag across English text in the PDF page.
- Reader header shows a compact `Selection ready` or `PDF selection ready` status after selection.
- Kept the change lightweight: no modal, no new PDF architecture, no page-aware context migration.

User value:

- Users get immediate confirmation that their selection was captured.
- PDF selection feels less ambiguous because both Reader and Explain acknowledge it.
- The Explain action is easier to understand without adding a tutorial layer.

Verification:

- `swift build`
- `Scripts/verify-round.sh --package`

Reusable lesson:

- Interaction polish should clarify the next action at the point of work. For this app, a small status near selection beats a heavier onboarding surface.

## R45 - Explain Quality Evaluation

Date: 2026-06-14

Tag: `r45-explain-quality-evaluation`

Purpose: create a lightweight quality baseline for the Explain flow so prompt, parser, or Preview changes do not silently weaken the learning experience.

Implemented:

- Added `NativeSpeakerExplainQualityChecks` as a SwiftPM executable.
- Added six fixed reading samples covering idiom/context, hedged tone, discourse links, phrasal verbs, complex sentence structure, and common learner misunderstanding.
- The baseline uses `PreviewAIClient`, so it does not require an API key or call a live provider.
- Checks structure and teaching signals instead of comparing full prose snapshots.
- Verifies non-empty explanation fields, multiple usage scenarios, 2-5 key phrases, selected-expression coverage, context/tone signals, grammar signals, and learner-risk/register guidance.
- Added the quality baseline to `Scripts/verify-round.sh`.
- Updated README, manual smoke test, Dashboard, and maintenance log.

User value:

- Explain quality becomes easier to protect as the app evolves.
- Future prompt or provider work has a small, repeatable baseline before manual review.
- Users should see more consistent coaching structure instead of explanations drifting toward generic translation.

Verification:

- `swift run NativeSpeakerExplainQualityChecks`
- `Scripts/verify-round.sh --package`

Reusable lesson:

- AI quality checks should start as stable structure and signal checks. Full semantic scoring can wait until we have real failure examples.

## R44 - Harness Baseline

Date: 2026-06-14

Tag: `r44-harness-baseline`

Purpose: reduce round-closing mistakes by collecting the standard verification commands into one lightweight project script.

Implemented:

- Added `Scripts/verify-round.sh` as the standard round verification entry point.
- Default run covers `swift build`, `NativeSpeakerCoreChecks`, `NativeSpeakerSmokeTests`, `NativeSpeakerAIValidation`, Dashboard inline script parsing, and `git diff --check`.
- Added `--package` to include the local macOS app bundle build and Desktop launcher refresh.
- Added `--no-ai-validation` for a faster local-only pass when provider validation is intentionally skipped.
- Updated README and manual smoke test preflight to use the script.
- Updated Dashboard to make the current verification entry point discoverable.

User value:

- Every round can be closed with one command instead of a hand-copied command list.
- The app is less likely to ship with a missed smoke test, broken Dashboard script, or packaging regression.
- The harness stays local and dependency-free, so it does not add external tool risk.

Verification:

- `Scripts/verify-round.sh --no-ai-validation`
- `Scripts/verify-round.sh --package`

Reusable lesson:

- Keep the harness boring. A single reliable script is more valuable right now than a new external framework.

## R43 - PDF Import Feedback

Date: 2026-06-14

Tag: `r43-pdf-import-feedback`

Purpose: make PDF import behavior visible by telling users whether a PDF used its embedded text layer or OCR fallback.

Implemented:

- Added `PDFTextExtractionResult` with `text` and `method`.
- Added `PDFTextExtractionMethod.textLayer` and `.ocrFallback` for import feedback and checks.
- Kept `extractText(from:)` as a compatibility wrapper around the richer extraction result.
- PDF imports now pass extraction method into `ImportFeedback`.
- The bottom import feedback toast shows `PDF text layer imported` or `PDF OCR fallback imported` with the existing word/character summary.
- Added core checks for both embedded-text and OCR-fallback PDF paths.
- Updated smoke tests to confirm the generated PDF fixture uses embedded text extraction.

User value:

- Users can immediately understand why a PDF import was fast and accurate, or why a scan needed OCR.
- The app gives this trust signal without adding a modal, Settings field, or extra PDF workflow step.
- Future PDF issues are easier to diagnose because the extraction path is now explicit.

Verification:

- `swift build`
- `swift run NativeSpeakerCoreChecks`
- `swift run NativeSpeakerSmokeTests`
- `swift run NativeSpeakerAIValidation`
- Dashboard inline script parse
- `git diff --check`
- `NSR_CREATE_DESKTOP_ALIAS=1 Scripts/package-macos-app.sh`

Reusable lesson:

- Import confidence should be shown at the moment of import. Keep it lightweight unless users need a correction workflow.

## R42 - Reading State Memory

Date: 2026-06-14

Tag: `r42-reading-state-memory`

Hotfix tag: `r42-reading-state-memory-hotfix`

Purpose: return readers to the document and PDF page they were using before closing the app.

Implemented:

- Added `ReadingStateStore` for non-sensitive reading state in `UserDefaults`.
- Restores the last selected document on launch when it still exists, otherwise falls back to the newest library document.
- Saves the selected document whenever the user changes Library selection, imports content, loads the demo, or deletes the current document.
- Saves a PDF page index per document from `PDFViewPageChanged`.
- Restores PDFs to the saved page when reopening the same document.
- Keeps restore page-level only; exact scroll offset and previous selection are not restored.
- Added core checks for selected-document and per-PDF page index persistence.

Hotfix:

- User testing showed the document restored but a long PDF still reopened near the cover.
- `PDFViewPageChanged` was not reliable enough for continuous scrolling and selection workflows.
- Added macOS PDF scroll-view bounds observation so scrolling saves the current page continuously.
- Selection changes now also save the selected page before updating Explain selection.

User value:

- A long PDF no longer restarts from page one after closing and reopening the app.
- The app feels more like a real reader because it preserves reading continuity.
- Avoiding selection restore keeps Explain honest: users still choose the text they want explained in the current session.

Verification:

- `swift build`
- `swift run NativeSpeakerCoreChecks`
- `swift run NativeSpeakerSmokeTests`

Reusable lesson:

- Reading memory should start with the durable state users notice most: document and page. Exact scroll offsets can come later if they prove necessary.

## R41 - Screenshot Cleanup v2 Evaluation

Date: 2026-06-14

Tag: `r41-screenshot-cleanup-v2-evaluation`

Purpose: evaluate real screenshot samples before expanding the OCR cleanup rules, then add only high-confidence YouTube/comment cleanup behavior.

Implemented:

- Reviewed four real samples: YouTube video description, YouTube comments, and two ordinary app text-area screenshots.
- Confirmed v1 did not clean these YouTube samples because they did not match the existing X/Twitter-style social signals.
- Added a video-platform cleanup profile that triggers only when OCR contains high-confidence video/comment signals such as handle metadata, multiple hashtag tokens, episode metadata, watch links, subscribe text, or affiliate-link disclosure.
- Removes high-confidence YouTube/comment noise: username metadata, standalone like/reply counts, avatar initials, and short OCR interaction-noise lines.
- Keeps ordinary app screenshots conservative, including settings text and `Save` UI text.
- Keeps readable YouTube material such as video title, description body, episode line, hashtags, links, and comment bodies.
- Did not add cleanup preview or restore UI yet; import feedback remains lightweight.

User value:

- YouTube comment screenshots become more useful as reading material because comment text is less interrupted by UI counts and OCR button noise.
- Video description screenshots keep the parts learners may want to read while removing obvious short UI noise.
- Ordinary screenshots remain close to raw OCR, reducing the chance of silent content loss.

Verification:

- `swift build`
- `swift run NativeSpeakerCoreChecks`
- `swift run NativeSpeakerSmokeTests`

Reusable lesson:

- Sample-driven OCR cleanup works better than expanding a global rule list. Detect the screenshot family first, then apply narrow rules to that family only.

Tooling candidates to remember:

- GitHub skills are optional design aids, not default dependencies. Re-check fit before installing, and treat stars as a discovery signal rather than proof of product judgment.
- `twostraws/SwiftUI-Agent-Skill` and `AvdLee/SwiftUI-Agent-Skill`: first candidates when a meaningful SwiftUI UI/interaction round needs outside critique, especially Settings, Reader/Explain flow, accessibility, layout, or performance review.
- `Wholiver/swiftui-design-skill`: optional visual design review aid when the app needs stronger hierarchy direction before a larger interface polish round.
- `twostraws/Swift-Agent-Skills`: optional broader Swift agent workflow reference if a future round mixes Swift design, implementation, and review process.
- `vabole/apple-skills`: optional Apple platform reference when adopting newer macOS/iOS APIs or doing system-level polish.

Engineering library candidates to remember:

- `pointfreeco/swift-snapshot-testing`: consider after formal test targets exist and we want visual regression coverage for key SwiftUI states.
- `nalexn/ViewInspector`: consider after formal XCTest or Swift Testing targets exist and we need view-state assertions.
- `realm/SwiftLint` and `nicklockwood/SwiftFormat`: defer until we want a style gate; introduce carefully to avoid broad formatting diffs.
- `pointfreeco/swift-composable-architecture`: do not introduce now. Revisit only if app state grows beyond the current view-model/repository shape and a real architecture migration is worth the diff.

Harness decision:

- Keep using the current lightweight project harness first: `swift build`, `NativeSpeakerCoreChecks`, `NativeSpeakerSmokeTests`, and `NativeSpeakerAIValidation`.
- Before adding external harnesses, consider a small local `verify-fast` script and a screenshot-cleanup evaluation harness for local samples.
- `awizemann/harness` is a good future candidate for macOS UX friction testing, but should not become a hard dependency until MurMur Reader's main flow is more stable.

## R40 - Display Brand Rename

Date: 2026-06-13

Tag: `r40-display-brand-rename`

Purpose: move the visible product identity to `MurMur Reader` without risking existing local data, Keychain items, or provider settings.

Implemented:

- Changed the macOS window title to `MurMur Reader`.
- Updated the local app bundle display name to `MurMur Reader.app`.
- The packaging script removes older generated `Native Speaker Reader.app` bundles to avoid duplicate Finder launch targets.
- Fixed the Desktop launcher rename path: an old `Native Speaker Reader` symlink could point to the removed generated app and produce Finder's "original item can't be found" error.
- Updated README, manual smoke test, Dashboard, and maintenance log display references.
- Kept Swift package/product names, bundle id, Keychain service, UserDefaults keys, and Application Support directories unchanged for compatibility.

User value:

- The app now feels closer to a real named product instead of a technical project title.
- Existing saved API key, provider configuration, library data, layout memory, and history remain in place.
- The rename is easy to review and rollback because it is display-layer only.

Reusable lesson:

- Brand changes should be staged. Rename what users see first, then migrate internal identifiers only when there is a tested data migration and a clear reason.
- When a generated `.app` is renamed, also migrate or remove desktop launchers that point to the generated bundle. Otherwise the app can be healthy while the user's visible launcher is broken.
- App bundles created inside the current Documents/File Provider path can have `com.apple.FinderInfo` or fileprovider xattrs reattached by macOS after cleanup. Basic `codesign --verify` can still pass; strict verification may fail because of the local folder metadata. Treat that as a local packaging-environment note, not as a Keychain/data migration issue.

## R39 - Gentle Live Requirement Guidance

Date: 2026-06-13

Tag: `r39-gentle-live-guidance`

Purpose: make the Preview vs Live boundary visible before users try to explain their own imported reading.

Implemented:

- Demo/sample documents can still use Preview without an API key.
- User-imported text, screenshots, and PDFs now require a live provider even when the app is launched in demo mode.
- The Explain panel shows a gentle live-provider guidance block when a real imported document needs setup.
- The guidance explains why live provider setup matters and includes an `Open Settings` action.
- AI service wording now says `Connect Live Explanations` instead of a blunt missing-key message.

User value:

- Users understand the difference between trying the app with demo content and explaining their own real reading.
- The app stays honest about Preview without making the setup feel like an error.
- The next action is discoverable from the place where the user wants to explain.

Reusable lesson:

- Trust boundaries should appear before failure. When a product refuses to simulate a real result, explain the reason in user language and put the next action nearby.

## R38 - Import Feedback

Date: 2026-06-13

Tag: `r38-import-feedback`

Purpose: make automatic screenshot cleanup visible without interrupting the import-to-reading flow.

Implemented:

- Replaced the plain status string with structured `ImportFeedback`.
- Added a compact bottom toast with icon, title, and detail.
- Screenshot cleanup imports now report how many obvious UI noise lines were removed.
- Cleanup feedback stays visible a little longer than generic success messages.
- Added a reusable cleanup feedback summary in `ScreenshotTextCleaningResult`.

User value:

- Users can trust that the app cleaned the screenshot intentionally, not silently.
- Import remains fast and low-friction; no modal or extra form blocks reading.
- The feedback prepares a natural path for a future cleanup preview if we need one.

Reusable lesson:

- Automatic content transformations should be visible but lightweight. Start with a clear summary before adding heavier before/after review UI.

## R37 - Screenshot Text Cleanup

Date: 2026-06-13

Tag: `r37-screenshot-text-cleanup`

Purpose: make imported social screenshots read more like clean reading material before users select text and ask for an explanation.

Implemented:

- Added `ScreenshotTextCleaner` as a deterministic local cleanup pass after image OCR.
- Detects social screenshot signals before applying stronger cleanup.
- Removes obvious navigation labels, social action labels, standalone counts, view metrics, short timestamps, repeated lines, and extra whitespace.
- Keeps plain OCR text close to the original when the image does not look like a social screenshot.
- Updated smoke tests to cover OCR cleanup on a noisy social screenshot fixture.

User value:

- Imported X/Twitter-style screenshots are easier to read and select from.
- Explain receives cleaner surrounding context, which improves answer quality without changing provider settings.
- Ordinary image imports remain conservative, reducing the risk of deleting real article text.

Reusable lesson:

- OCR cleanup should be staged and conservative. Detect the document shape first, then remove high-confidence noise; avoid global rules that can silently erase useful reading content.

## R36 - Provider Diagnostics

Date: 2026-06-13

Tag: `r36-provider-diagnostics`

Purpose: make live provider failures understandable and fixable now that real imported content is being explained through user-selected providers.

Implemented:

- Added `AIProviderDiagnostics` to classify common live provider failures.
- Covered missing API key, rejected key/account, model or endpoint not found, API type mismatch, provider busy/rate-limited, network/Base URL problems, secure connection failures, invalid configuration, empty selection, and invalid provider response.
- Settings `Check Connection` failures now show short repair suggestions.
- Explain live failures show the same diagnostic language next to Retry.
- Added core checks for representative diagnostic cases.

User value:

- Users no longer have to decode raw HTTP errors when a provider fails.
- The app points to the likely repair action: key, account permission, model name, Base URL, API type, provider availability, or network.
- Settings stays preset-first and compact while still being useful when something breaks.

Reusable lesson:

- Provider errors should be translated into product actions, not exposed as raw implementation details. Keep raw messages short, redacted, and paired with safe next steps.

## R35 - Explanation Quality Template

Date: 2026-06-13

Tag: `r35-explanation-quality-template`

Purpose: make explanations more stable and coach-like without changing the saved History schema.

Implemented:

- Added `ExplanationPromptTemplate` as a reusable core prompt contract.
- Strengthened the live AI prompt around literal meaning, contextual meaning, tone, grammar, reusable chunks, and learner misunderstandings.
- Updated `PreviewAIClient` so no-key demo explanations follow the same learning shape.
- Renamed Explain sections from generic `使用场景` / `重点表达` to `场景与语气` / `可复用表达`.
- Added checks that the prompt includes the coaching contract and strict JSON guidance.

User value:

- Each explanation is easier to compare and review because the structure is stable.
- Demo mode now previews the real learning experience more accurately.
- The app gets closer to being a reading coach, not only a translation helper.

Reusable lesson:

- Treat prompts as product contracts. Put stable prompt templates in testable core code instead of burying them as private strings inside network clients.

## R34 - History Scope Polish

Date: 2026-06-13

Tag: `r34-history-scope-polish`

Purpose: make the current-document History filter self-explanatory instead of relying on a short technical label.

Implemented:

- Renamed the document scope switch from `This Document` to `Only This Document`.
- Added scope counts such as `1 here · 2 total`.
- Added a short helper line that changes when the scope filter is on or off.

User value:

- Users can tell that the switch filters History rather than deleting or changing data.
- Users can see whether turning the switch on will reveal useful current-document history before they click.

Reusable lesson:

- Binary filters should name both the scope and the consequence. A tiny count can explain the state better than another paragraph of helper text.

## R33 - Provider Identity and History Control

Date: 2026-06-13

Tag: `r33-provider-identity-history`

Purpose: make provider setup read like a product choice instead of a protocol form, preserve each provider's edited setup, and give users control over growing History.

Implemented:

- Explain AI path now shows provider identity, for example `Live · Kimi / Moonshot · kimi-k2.6`.
- Settings separates `Provider` from `Connection protocol`.
- Provider preset memory stores each preset's non-secret Base URL, API type, protocol, and model.
- The selected provider preset id is stored with non-secret provider settings, so edited provider setups do not drift to Custom after relaunch.
- History rows can be deleted with confirmation.
- History now paginates in the Explain panel with previous / next controls and a Page jump menu.

User value:

- Users can understand where explanations come from without learning the underlying OpenAI-compatible protocol first.
- Custom gateways and edited provider models no longer disappear when switching presets.
- Users can clean up unwanted history safely as their lookup library grows.

Issue found:

- Editing a known provider's Base URL or model can make URL-based preset matching ambiguous.
- SwiftUI struggled to type-check `ExplanationPanel.body` after adding multiple History modifiers.

Fix:

- Persist selected preset identity separately from the active connection configuration.
- Break `ExplanationPanel` into smaller view builders and use a simpler delete confirmation binding.

Reusable lesson:

- For preset-based product UI, do not infer user intent only from technical fields such as Base URL. Store the user's chosen preset identity when it is non-sensitive.
- For complex SwiftUI panels, split stateful modifiers and subviews early to keep type checking reliable.

## R32 - macOS App Bundle

Date: 2026-06-13

Tag: `r32-macos-app-bundle`

Purpose: make the app launch like normal macOS software instead of only through `swift run`.

Implemented:

- Added `Scripts/package-macos-app.sh`.
- Generates `dist/Native Speaker Reader.app`.
- Builds the release executable and copies it into `Contents/MacOS`.
- Writes a minimal macOS `Info.plist`.
- Generates a local `.icns` app icon.
- Applies ad-hoc codesigning for local launch.
- Keeps generated `dist/` output out of Git.
- Optional Desktop launcher uses a symlink to the `.app`.

User value:

- The app can be opened by double-clicking the generated `.app`.
- The product feels like a daily-use reader, not only a development command.

Verification plan:

- `swift build -c release`
- `Scripts/package-macos-app.sh`
- `open "dist/Native Speaker Reader.app"`
- `swift run NativeSpeakerCoreChecks`
- `swift run NativeSpeakerSmokeTests`
- `swift run NativeSpeakerAIValidation`

Notes:

- This is a local-use app bundle, not a notarized public distribution build.
- For sharing with other Macs later, add Developer ID signing, notarization, and a DMG or installer flow.
- Finder-created alias files can add `com.apple.FinderInfo` to the target `.app`, which breaks strict codesign verification. Prefer a symlink-style Desktop launcher for this local workflow.

## R31 - Provider Presets

Date: 2026-06-13

Tag: `r31-provider-presets`

Purpose: make provider setup preset-first instead of asking users to start with technical connection fields.

Implemented:

- Added OpenAI, Custom, DeepSeek, Kimi / Moonshot, MiniMax, and GLM / Zhipu presets.
- Moved Base URL, API type, and Model into progressive Connection Details.
- Kept API Key separate and Keychain-only.
- Added preset checks in `NativeSpeakerCoreChecks`.

Issue found:

- App startup could hang at `Preparing reader...` when `SecItemCopyMatching` blocked while reading Keychain on the main actor.
- `NativeSpeakerAIValidation` could also hang when trying to read Keychain without an environment key.

Fix:

- App startup no longer synchronously reads Keychain before showing the main window.
- Document-change status refreshes use an async path.
- AIValidation reads `AI_PROVIDER_API_KEY` / `OPENAI_API_KEY` first, then gives Keychain lookup a short timeout and falls back to preview validation.

Reusable lesson:

- Do not put Keychain reads on the launch-critical main actor path.
- CLI validation tools should never block forever on OS credential services. Prefer environment variables first and use timeouts for Keychain fallback.

## Maintenance Practice

For each meaningful round:

1. Keep the diff small and reviewable.
2. Run the fastest relevant automated checks.
3. Update README and Dashboard when user-facing behavior changes.
4. Add a maintenance note when a bug teaches a reusable lesson.
5. Commit and tag successful milestones.
6. Keep secrets out of logs, screenshots, docs, and app bundles.

Future skill idea:

- After the product stabilizes, extract this workflow into a Codex skill for local macOS SwiftUI product rounds: plan, implement, package, verify, document, tag, and record lessons.

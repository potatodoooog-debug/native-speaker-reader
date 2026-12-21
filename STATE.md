# MurMur Reader State

Last updated: 2026-12-21

## Current Snapshot

- Latest round: R90 Pure Reading & Clean Voice Upgrade (`0.47.0` build `47`: added pure unit-tested `WorkspaceLayoutCalculator` in `NativeSpeakerCore` with zero-width collapsible left `Library` & right `Explain` panels via native `sidebar.left` / `sidebar.right` toolbar toggles and persisted `@AppStorage` visibility, merged `Focus` menu into `Layout` (`All Panels` / `Pure Reader` / `Explain Focus`) while keeping proportion presets visibility-safe, persistent `ReaderPane` identity across 1/2/3-col switches, `720pt` MacBook half-screen `minWidth`, keyboard shortcuts `⌘\` / `⌥⌘\` / `⇧⌘R` / `⌥⌘L` + `Esc` stop-speech local monitor, and clean verbatim Gemini TTS with `speechMetadata.style` + HTTP 400 retry fallback + `gemini-v2` cache invalidation).
- Latest tag target: `r90-pure-reading-clean-voice-review` (previous: `r90-pure-reading-clean-voice`, `r89-agent-install-beta-readiness`, `r88-settings-voice-clarity-review`).
- Previous round: R89 Friend Beta & Agent-Install Readiness (`r89-agent-install-beta-readiness`).
- App display name: `MurMur Reader`.
- Internal package/product, bundle id, Keychain service (`"NativeSpeakerReader"`), UserDefaults keys, and Application Support directory still use `NativeSpeakerReader`.
- Current double-click app path: `dist/MurMur Reader.app`.
- Current Desktop launcher: `~/Desktop/MurMur Reader`.
- Current release posture: private friend beta planning (macOS 14+ Apple Silicon first), not public release.
- Current local app version: `0.47.0` build `47`.
- Technical tester entry path: `README.md` `Quick Install (For Friends & AI Agents)` + `Docs/technical-tester-quickstart.md` + `Docs/friend-beta-handoff-message.md` (GitHub clone to `~/MurMurReader` + AI Agent/CLI local build with built-in `Update & Relaunch`).

## Standard Commands

```sh
swift build
swift run NativeSpeakerCoreChecks
swift run NativeSpeakerExplainQualityChecks
swift run NativeSpeakerSmokeTests
Scripts/verify-round.sh --no-ai-validation
NSR_CREATE_DESKTOP_ALIAS=1 Scripts/package-macos-app.sh
```

Optional local real-PDF probe (when representative imported PDF exists) and demo launch:

```sh
swift run NativeSpeakerPDFRegression
NSR_DEMO=1 swift run NativeSpeakerApp
```

## Key Guardrails & Architecture Notes

- Per-preset API keys: `ProviderAPIKeyStore` isolates Keychain keys by `api-key.<presetID>` (`NativeSpeakerKeychainAccount.apiKeyAccount(forPresetID:)`) with one-time migration from legacy `openai-api-key`.
- Settings & Voice Clarity (R88): `SettingsSheet` is modularized across `SettingsSheet.swift`, `SettingsModelsTab.swift`, `SettingsVoiceTab.swift`, `SettingsGeneralTab.swift`, and `SettingsComponents.swift`, with 2 sidebar groups (`OFFICIAL` / `PROXY & CUSTOM`), declarative `deprecatedModelAliases` auto-healing (`deepseek-chat`/`deepseek-v4-flash` -> `deepseek-flash`, `gemini-2.5-flash` -> `gemini-3.8-flash`, `gpt-4.1-mini` -> `gpt-6-luna`), `AIModelCatalogCache` (`DiscoveredModelsCache.json`, 24h TTL, baseURL-scoped) feeding both Chat (`Models ▾` combo picker) and TTS (`availableSpeechModels(for:)`) via one `GET /models` call, 1-click `改用 <model> 并重测` on 400 unsupported-model errors, read-only locked `Protocol` on official/proxy presets, open string-backed TTS model IDs (`gemini-3.8-flash-lite-tts` default) & gender-labeled `SpeechVoiceOption` decoupled from `Style`, and inline `lastPlaybackResult` latency/fallback feedback in `Settings > Voice`. `SpeechAPIKeyStore` shares both `api-key.openAI` and `api-key.gemini` when dedicated speech keys are absent.
- Text scroll & selection: `SelectableReadingTextView` tracks `documentID`, rebinds Coordinator callbacks in `updateNSView`, coalesces scroll writes, restores per-document scroll fractions without clobbering `TextRevealRequest`, and guards oversized selections (`SelectionSizeGuard`).
- Document deletion: both Reader header and Library sidebar require confirmation before deleting a document (`History` and `Favorites` remain intact).
- Async Explain safety: `explainSelectionAsync()` guards against concurrent triggers and captures target document/selection/provider before `await`.
- `ReadingDocument.textMetrics` caches word/character analysis in memory without changing the 8-field `Library.json` format.
- Sidebar & Favorites tree: `LibrarySidebar` uses a single book-grouped tree with collapsible per-book Favorites (`★ N` disclosure pill independent from selecting the book), `Collapse All`, persisted expansion state in `ReadingStateStore`, and a conditional collapsed `Removed Sources` section for orphaned favorites.
- PDF context isolation: `PDFKitReadingView` emits `PDFSelectionSnapshot` with selected page indices and a page-scoped `pageContextWindow` (±900 chars of adjacent pages), which `PDFSelectionPayloadBuilder` prefers before falling back to full-document search.
- Dual-mode App Updater: `AppUpdater.swift` detects `.localGitRepository` (`<repo>/dist/MurMur Reader.app`) vs `.standaloneRelease`, supports silent 24h launch check + `MurMur Reader > Check for Updates...` + Settings `Updates` section + `UpdateSheet` (`Update & Relaunch` with dirty-tree guard and build-before-package safety, or `Open GitHub Releases`), plus `Scripts/update-local.sh`.
- Dedicated Bookshelf: `BookshelfView` (`Cmd + 0` or toolbar `Bookshelf` / `Reader` button) provides Grid/List views, `All`/`PDF`/`Screenshots`/`Text` filters, search, 4 sort modes, `BookshelfProgressFormatter` progress labels, drag-and-drop multi-file import, inline-validated `RenameDocumentSheet` (shared in `RenameDocumentSheet.swift` across Bookshelf, Reader `⋯` menu, and Library context menu), confirmed delete, and `★ N` review jumps linked to R83's sidebar. Cold start opens directly into the last-read document (or Bookshelf if the library is empty).
- Async Cover Cache: `CoverThumbnailService` renders PDF page-1 thumbnails and 480px downsampled image thumbnails off the main thread as `Sendable` PNG `Data` cached in `<Application Support>/NativeSpeakerReader/Thumbnails/<UUID>.png` and `@MainActor` `NSCache`, without modifying `Library.json`'s 8-field schema.
- Reader Studio & Floating Selection Pill: `ReaderPreferences` persists font (`Sans`/`Serif`), size (`14–22pt`), line spacing, centered reading width, dynamic Light/Dark paper tones (`System`/`Warm Paper`/`Crisp`), and speech accent/speed in `UserDefaults` (`ReadingStateStore`). `SelectableReadingTextView` applies typography/tone updates without resetting scroll or clearing active reveal highlights; `PDFKitReadingView` adds `Page X / N` jump popover, zoom (`− / Fit / +`), and conditional `Outline` TOC popover. Both emit `isFlipped`-safe selection overlay rects on mouse-up / debounce (and dismiss immediately on scroll) for `FloatingSelectionPill` (`Explain ⌘↩`, `Listen`, `Copy`).
- Explain Studio & Offline Native Speech: `ExplanationPanel` uses an `Explain | History` segmented workspace, unified `ExplanationNoteView` (1-click Favorite, Listen, Copy formatted note, interactive `PhraseCapsuleFlowLayout` chips), calm skeleton loading, and `HistoryQuery` live search + `All / Favorites` + `This Book` scope filters with permanently mounted `HistoryRow` icon buttons.
- Pure Reading & Workspace Layout (R90): `WorkspaceLayoutCalculator` (`Sources/NativeSpeakerCore/WorkspaceLayout.swift`) governs all 4 panel-visibility modes (`3-col`, `Reader+Explain`, `Library+Reader`, `Pure Reader`) with exact `5pt` divider accounting, `720pt` MacBook half-screen floor scaling, and hidden-column proportion preservation during 2-col drags. `ContentView` persists `isLibraryVisible` / `isExplainVisible` via `@AppStorage` (keeping `isExplainFocus` ephemeral), renders `ReaderPane` in a single persistent `HStack(spacing: 0)` slot, replaces the separate `Focus` menu with `[sidebar.left]` / `[sidebar.right]` toolbar toggles and a merged `Layout` menu (`All Panels`, `Pure Reader`, `Explain Focus`), auto-expands `Explain` on `Explain ⌘↩` and `Library` on `★ N` review jumps, and wires `⌘\`, `⌥⌘\`, `⇧⌘R`, `⌥⌘L`, and `Esc` speech stop.
- Clean Verbatim Gemini TTS (R90): `OnlineSpeechSynthesisClient` sends strictly verbatim `parts[0].text` with structured `parts[0].speechMetadata.style` (omitted upfront for legacy `2.5` models and automatically retried once without `speechMetadata` on HTTP 400 schema rejection), while `SpeechAudioCache` namespaces Gemini clips under `"gemini-v2"` to bypass pre-R90 cached audio containing spoken prompts without affecting OpenAI/xAI/Custom caches.
- Expressive Neural Speech & Follow-up Q&A: `SpeechService` pairs `AVAudioPlayer` (cached/online WAV & MP3 via `OnlineSpeechSynthesisClient` and 50 MB / 200-clip SHA-256 `SpeechAudioCache`) with `AVSpeechSynthesizer` (`OfflineSpeechTextNormalizer` + `installedOfflineVoiceQuality`), using `loadingSpeechID` and `playbackGeneration` cancellation guards plus Swift-6-safe `nonisolated` delegates; `SpeechAPIKeyStore` isolates `speech-api-key.<engineID>` with safe `.openAI` fallback to `api-key.openai`. `FollowUpSectionView` embeds borderless `追问笔记` annotations in `LookupHistoryItem.followUps` (without altering `ReadingDocument`'s 8-field `Library.json` schema), with focus-revealed 3 quick-ask chips (`0.18s` macOS blur guard), `ScrollViewReader` auto-scroll, and automatic `HistoryQuery` / `HistoryClipboardFormatter` integration.
- Keep API keys in Keychain or local env vars only; never commit secrets, real user data, or hardcoded user home directory paths.
- Keep `LOOP.md` lightweight: update `STATE.md` + `Docs/maintenance-log.md` every round, `README.md` / `Docs/manual-app-smoke-test.md` when behavior changes, and `Docs/dashboard.html` on visual milestones.

## Next Candidate Tasks

1. Owner double-click verification of `0.47.0` (desktop `MurMur Reader`: `[sidebar.left]` / `[sidebar.right]` toggles, merged `Layout` menu, `⌘\` / `⌥⌘\` / `⇧⌘R` / `⌥⌘L` / `Esc`, `720pt` half-screen resize, and clean Gemini voice synthesis without spoken prompt prefixes).
2. Share the updated `0.47.0` GitHub + AI-Agent handoff message (`Docs/friend-beta-handoff-message.md`) with trusted macOS friends and collect feedback (including the Next-Milestone Vote) to choose R91 direction; refresh `Docs/dashboard.html` on the next visual milestone.

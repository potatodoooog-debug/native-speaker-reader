# MurMur Reader State

Last updated: 2026-12-14

## Current Snapshot

- Latest round: R85 Reader & Explain Studio Redesign + Offline Native Speech (`ExplanationPanel` `Explain | History` segmented workspace, unified editorial `ExplanationNoteView`, interactive `可复用表达` phrase capsules, floating liquid-glass selection pill, `Aa` typography popover with dynamic paper tones, PDF page jump/zoom/outline controls, and offline `AVSpeechSynthesizer` English pronunciation).
- Latest tag target: `r85-reader-explain-redesign-review` (base: `r85-reader-explain-redesign`).
- Previous round: R84 Dedicated Bookshelf (`r84-dedicated-bookshelf`).
- App display name: `MurMur Reader`.
- Internal package/product, bundle id, Keychain service (`"NativeSpeakerReader"`), UserDefaults keys, and Application Support directory still use `NativeSpeakerReader`.
- Current double-click app path: `dist/MurMur Reader.app`.
- Current Desktop launcher: `~/Desktop/MurMur Reader`.
- Current release posture: private friend beta planning (macOS 14+ Apple Silicon first), not public release.
- Current local app version: `0.43.0` build `43`.
- Technical tester entry path: GitHub clone + CLI/agent quickstart in `Docs/technical-tester-quickstart.md` (zip fallback: `MurMur Reader-0.40.0-friend-beta.1-macos-arm64.zip` in `dist/`).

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
- Settings isolation: `ReaderViewModel` separates persisted active provider state (`activeProviderConfiguration`, `activeProviderPresetID`, `hasSavedActiveAPIKey`) from Settings draft state (`providerConfigurationDraft`, `selectedProviderPresetID`, `apiKeyDraft`, `hasSavedAPIKey`), with rollback on Cancel/Esc and no side effects on `Remove`.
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
- Explain Studio & Offline Native Speech: `ExplanationPanel` uses an `Explain | History` segmented workspace, unified `ExplanationNoteView` (1-click Favorite, Listen, Copy formatted note, interactive `PhraseCapsuleFlowLayout` chips), calm skeleton loading, and `HistoryQuery` live search + `All / Favorites` + `This Book` scope filters with permanently mounted `HistoryRow` icon buttons. `SpeechService` wraps `AVSpeechSynthesizer` with utterance-token race guarding and `SettingsSheet > Pronunciation` (`US/UK`, `0.85×/1.0×/1.15×`, `Test Voice`).
- Keep API keys in Keychain or local env vars only; never commit secrets, real user data, or hardcoded user home directory paths.
- Keep `LOOP.md` lightweight: update `STATE.md` + `Docs/maintenance-log.md` every round, `README.md` / `Docs/manual-app-smoke-test.md` when behavior changes, and `Docs/dashboard.html` on visual milestones.

## Next Candidate Tasks

1. Double-click desktop `MurMur Reader` to visually verify R85 (floating selection pill across Text & PDF, `Aa` typography & Warm Paper in Light/Dark mode, PDF page jump/zoom/outline, `Explain | History` studio note, and offline pronunciation) and refresh `Docs/dashboard.html` screenshots after visual review if desired.
2. Send GitHub/CLI quickstart & updater workflow to technical friend tester and collect feedback (`Docs/technical-tester-quickstart.md`).

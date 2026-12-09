# MurMur Reader State

Last updated: 2026-12-09

## Current Snapshot

- Latest round: R83 Sidebar Book-Grouped Favorites, PDF Page Context & Dual-Mode App Updater.
- Latest tag target: `r83-sidebar-pdf-updater`.
- Previous round: R82 Trust & Safety Hotfix (`r82-trust-safety-hotfix`).
- App display name: `MurMur Reader`.
- Internal package/product, bundle id, Keychain service (`"NativeSpeakerReader"`), UserDefaults keys, and Application Support directory still use `NativeSpeakerReader`.
- Current double-click app path: `dist/MurMur Reader.app`.
- Current Desktop launcher: `~/Desktop/MurMur Reader`.
- Current release posture: private friend beta planning (macOS 14+ Apple Silicon first), not public release.
- Current local app version: `0.41.0` build `41`.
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
- Keep API keys in Keychain or local env vars only; never commit secrets, real user data, or hardcoded user home directory paths.
- Keep `LOOP.md` lightweight: update `STATE.md` + `Docs/maintenance-log.md` every round, `README.md` / `Docs/manual-app-smoke-test.md` when behavior changes, and `Docs/dashboard.html` on visual milestones.

## Next Candidate Tasks

1. Send R83 GitHub/CLI quickstart & updater workflow to technical friend tester and collect feedback (`Docs/technical-tester-quickstart.md`).
2. R84: Dedicated Bookshelf view (use `/plan` after collecting external tester feedback).

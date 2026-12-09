# MurMur Reader State

Last updated: 2026-12-09

## Current Snapshot

- Latest round: R82 Trust & Safety Hotfix.
- Latest tag target: `r82-trust-safety-hotfix`.
- Previous round: R81 Technical Tester Quickstart (`r81-technical-tester-quickstart`).
- App display name: `MurMur Reader`.
- Internal package/product, bundle id, Keychain service (`"NativeSpeakerReader"`), UserDefaults keys, and Application Support directory still use `NativeSpeakerReader`.
- Current double-click app path: `dist/MurMur Reader.app`.
- Current Desktop launcher: `~/Desktop/MurMur Reader`.
- Current release posture: private friend beta planning (macOS 14+ Apple Silicon first), not public release.
- Current local app version: `0.40.0` build `40`.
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
- Keep API keys in Keychain or local env vars only; never commit secrets, real user data, or hardcoded user home directory paths.
- Keep `LOOP.md` lightweight: update `STATE.md` + `Docs/maintenance-log.md` every round, `README.md` / `Docs/manual-app-smoke-test.md` when behavior changes, and `Docs/dashboard.html` on visual milestones.

## Next Candidate Tasks

1. Send R82 GitHub/CLI quickstart to first technical friend tester and collect feedback (`Docs/technical-tester-quickstart.md` / `Docs/friend-beta-handoff-message.md`).
2. R83: Left sidebar book-grouped collapsible Favorites (with orphaned-favorites fallback) + PDF page-scoped context extraction in `PDFSelectionPayloadBuilder`.
3. R84: Dedicated Bookshelf view (use `/plan` after collecting external tester feedback).

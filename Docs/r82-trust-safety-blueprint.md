# R82 Trust & Safety Hotfix — Zero-Ambiguity Implementation Blueprint

- **Round**: R82 (`r82-trust-safety-hotfix`)
- **Goal**: Close four P0 trust/safety defects and two zero-UI-risk stability defects before sending the GitHub/CLI beta to the first external friend tester, while lightening per-round documentation overhead and removing hardcoded local paths from public docs.
- **Out of Scope (Do NOT implement in R82)**:
  - Left sidebar book-grouped collapsible Favorites (deferred to R83).
  - PDF page-scoped context extraction in `PDFSelectionPayloadBuilder` (deferred to R83).
  - Dedicated Bookshelf view (deferred to R84).
  - Streaming SSE responses, storage split out of `Library.json`, signing/notarization, or iOS UI work.
  - Renaming internal package/product names, `BUNDLE_ID`, `KeychainStore.service` (`"NativeSpeakerReader"`), `Application Support` folder, or app version `0.40.0 (40)`.

---

## 1. Exact File Change List

### New File
1. `Sources/NativeSpeakerCore/ProviderAPIKeyStore.swift` — Per-preset Keychain routing and one-time legacy key migration.

### Modified Code Files
2. `Sources/NativeSpeakerCore/KeychainStore.swift` — Add `KeychainStoring` protocol (using Swift 6 `ExistentialAny`-safe design) and `NativeSpeakerKeychainAccount.apiKeyAccount(forPresetID:)`.
3. `Sources/NativeSpeakerCore/Models.swift` — Cache `ReadingDocument.textMetrics` without altering `Codable` JSON format.
4. `Sources/NativeSpeakerAIValidation/main.swift` — Resolve active preset before Keychain read; read per-preset key via `ProviderAPIKeyStore`.
5. `Sources/NativeSpeakerApp/ReaderViewModel.swift` — Separate persisted active provider state from Settings draft state; per-preset Keychain read/save/remove; Settings Cancel rollback; fix `removeAPIKey()` empty-Custom error; add `deleteDocument(_:)`; guard `explainSelectionAsync()` against concurrent triggers and document switches.
6. `Sources/NativeSpeakerApp/SettingsSheet.swift` — Sync draft on appear; rollback on Cancel/Esc dismiss; keep sheet open if Save fails validation; display provider-specific API key status copy.
7. `Sources/NativeSpeakerApp/SelectableReadingTextView.swift` — Accept `documentID`, make Coordinator callbacks mutable (`var`), rebind callbacks in `updateNSView`, restore `initialScrollFraction` on document switch without clobbering `TextRevealRequest`, guard programmatic scroll updates, and coalesce rapid scroll writes.
8. `Sources/NativeSpeakerApp/ReaderPane.swift` — Pass `documentID` to `SelectableReadingTextView`; add delete confirmation dialog to `ReaderHeader`.
9. `Sources/NativeSpeakerApp/LibrarySidebar.swift` — Route document deletion through confirmation dialog; highlight active `DocumentRow` consistently with `FavoriteSidebarRow`.
10. `Sources/NativeSpeakerApp/ContentView.swift` — Update stale OpenAI-only Settings tooltip/hint text to mention AI provider presets & API keys.
11. `Sources/NativeSpeakerCoreChecks/main.swift` — Add TDD unit checks for Tasks 1, 3, and 5 (using in-memory secret store mock; NEVER touch the host macOS Keychain in automated tests).

### Modified Documentation Files
12. `AGENTS.md` — Update Documentation rules to lightweight round cadence.
13. `LOOP.md` — Align Step 7 documentation updates with lightweight cadence.
14. `Docs/dashboard.html` — Replace the hardcoded local user path in the hero command block with a repo-relative command only; do NOT rewrite the timeline.
15. `STATE.md` — Slim into a concise current handoff snapshot (replace the hardcoded local app path with `dist/MurMur Reader.app`; record R82 completion and R83/R84 roadmap).
16. `Docs/maintenance-log.md` — Prepend concise R82 log entry.
17. `Docs/manual-app-smoke-test.md` — Add R82 manual verification items (per-preset key isolation, Settings Cancel rollback, Document Delete confirmation, Text scroll restore).

---

## 2. Interface Contracts & Core Behavior

### Task 1: Per-Preset Keychain Isolation & One-Time Legacy Migration

#### `Sources/NativeSpeakerCore/KeychainStore.swift`
- Keep `KeychainStore` (`public let service: String`, default `"NativeSpeakerReader"`, `save`, `read`, `delete`) unchanged.
- Add:
  ```swift
  public protocol KeychainStoring: Sendable {
      func save(_ value: String, account: String) throws
      func read(account: String) throws -> String?
      func delete(account: String) throws
  }

  extension KeychainStore: KeychainStoring {}
  ```
- Extend `NativeSpeakerKeychainAccount`:
  - Keep `public static let openAIAPIKey = "openai-api-key"` (legacy shared account).
  - Add:
    ```swift
    public static func apiKeyAccount(forPresetID presetID: String) -> String {
        let trimmed = presetID.trimmingCharacters(in: .whitespacesAndNewlines)
        let resolvedID = AIProviderPreset.preset(id: trimmed)?.id ?? AIProviderPreset.custom.id
        return "api-key.\(resolvedID)"
    }
    ```

#### `Sources/NativeSpeakerCore/ProviderAPIKeyStore.swift`
- Note: `ExistentialAny` is enabled on `NativeSpeakerCore`, `NativeSpeakerApp`, and `NativeSpeakerSmokeTests`. Always write `any KeychainStoring`.
- Exact API and invariants:
  ```swift
  public struct ProviderAPIKeyStore: Sendable {
      private let secretStore: any KeychainStoring

      public init(secretStore: any KeychainStoring = KeychainStore()) {
          self.secretStore = secretStore
      }

      public func readKey(forPresetID presetID: String) throws -> String?
      public func hasSavedKey(forPresetID presetID: String) throws -> Bool
      public func saveKey(_ value: String, forPresetID presetID: String) throws
      public func deleteKey(forPresetID presetID: String) throws
      @discardableResult
      public func migrateLegacyKeyIfNeeded(activePresetID: String) throws -> Bool
  }
  ```
- **Strict Rules**:
  1. `readKey(forPresetID:)` reads ONLY `NativeSpeakerKeychainAccount.apiKeyAccount(forPresetID: presetID)`. It trims whitespace/newlines and returns `nil` if empty. It NEVER falls back to legacy `"openai-api-key"`.
  2. `hasSavedKey(forPresetID:)` returns `try readKey(forPresetID: presetID) != nil`.
  3. `saveKey(_:forPresetID:)` trims the key; if empty, throws `AIClientError.missingAPIKey`; otherwise writes to `apiKeyAccount(forPresetID:)`.
  4. `deleteKey(forPresetID:)` deletes ONLY `apiKeyAccount(forPresetID:)`.
  5. `migrateLegacyKeyIfNeeded(activePresetID:)`:
     - Reads legacy `NativeSpeakerKeychainAccount.openAIAPIKey`, trims whitespace.
     - If legacy is `nil` or empty -> return `false`.
     - Computes `targetAccount = NativeSpeakerKeychainAccount.apiKeyAccount(forPresetID: activePresetID)`.
     - Checks `existingTarget = try readKey(forPresetID: activePresetID)`.
     - If `existingTarget == nil`:
       - Calls `try secretStore.save(legacy, account: targetAccount)` FIRST. If this throws, STOP immediately without deleting legacy!
       - Calls `try secretStore.delete(account: NativeSpeakerKeychainAccount.openAIAPIKey)`.
       - Returns `true`.
     - If `existingTarget != nil`:
       - Keeps `existingTarget` intact; deletes stale legacy slot (`try secretStore.delete(account: NativeSpeakerKeychainAccount.openAIAPIKey)`).
       - Returns `false`.

#### `Sources/NativeSpeakerAIValidation/main.swift`
- Resolve `configurationStore`, `configuration`, and `selectedPreset` **before** reading the API key.
- In `readAPIKey(forPresetID:allowLegacyMigration:)`:
  - Env vars `AI_PROVIDER_API_KEY` and `OPENAI_API_KEY` still take priority.
  - Keychain path uses `ProviderAPIKeyStore()`:
    - When `allowLegacyMigration` is `true` (i.e., `!hasProviderEnvironmentOverride`), call `try store.migrateLegacyKeyIfNeeded(activePresetID: presetID)` inside the timeout-protected background closure.
    - Then return `try store.readKey(forPresetID: presetID)`.

---

### Task 2: Settings State Isolation, Cancel Rollback & `Remove` Fix

#### `Sources/NativeSpeakerApp/ReaderViewModel.swift`
- **Split persisted active state from Settings draft state**:
  - Persisted active state (consumed by Main Window: `ExplanationPanel`, `aiPathSummary`, `aiPathDetail`, `explanationClient()`, `explainSelectionAsync()`):
    - `@Published private(set) var activeProviderConfiguration: AIProviderConfiguration`
    - `@Published private(set) var activeProviderPresetID: String`
    - `@Published private(set) var hasSavedActiveAPIKey: Bool`
    - `@Published private(set) var aiServiceStatus: AIServiceStatus`
  - Settings draft state (consumed ONLY by `SettingsSheet`):
    - `@Published var providerConfigurationDraft: AIProviderConfiguration`
    - `@Published var selectedProviderPresetID: String`
    - `@Published var apiKeyDraft = ""`
    - `@Published var hasSavedAPIKey: Bool` (reflects whether `selectedProviderPresetID` has a saved key)
    - `var draftProviderDisplayIdentity: AIProviderDisplayIdentity` (for `selectedProviderPresetID` + `providerConfigurationDraft`)
    - `var draftAIServiceStatus: AIServiceStatus` (computed from `isDemoMode`, `DemoHarness.isDemoDocument(selectedDocument)`, and `hasSavedAPIKey ? "saved" : ""`)
    - `var providerDisplayIdentity: AIProviderDisplayIdentity` (uses `activeProviderPresetID` + `activeProviderConfiguration`)
- **Exact Lifecycle Rules**:
  1. **Startup (`init`)**:
     - Load persisted config, presetMemory, and `initialPreset.id` from `providerSettingsStore`.
     - Initialize both active and draft properties from those persisted values.
     - Startup `Task` runs `try? apiKeyStore.migrateLegacyKeyIfNeeded(activePresetID: activeProviderPresetID)` ONCE off the main actor, then reads key status for `activeProviderPresetID` and sets `hasSavedActiveAPIKey`, `hasSavedAPIKey`, and `aiServiceStatus`.
  2. **`beginSettingsSession()`** (called in `SettingsSheet.onAppear`):
     - Reloads draft from persisted active state (`providerConfigurationDraft = activeProviderConfiguration`, `selectedProviderPresetID = activeProviderPresetID`, `providerPresetMemory = providerSettingsStore.loadPresetMemory()`, `apiKeyDraft = ""`).
     - Refreshes `hasSavedAPIKey` for `selectedProviderPresetID`.
  3. **`applyProviderPreset(_ preset: AIProviderPreset)`**:
     - Remembers current draft in `providerPresetMemory`, updates `selectedProviderPresetID = preset.id`, `providerConfigurationDraft = providerPresetMemory.configuration(for: preset)`.
     - Clears `apiKeyDraft = ""` (prevents pasting Provider A's unsaved key into Provider B).
     - Resets `aiConnectionCheckStatus = .idle`.
     - Does NOT mutate `activeProviderConfiguration`, `activeProviderPresetID`, or `aiServiceStatus`.
     - Synchronously or asynchronously updates `hasSavedAPIKey` by checking `apiKeyStore.hasSavedKey(forPresetID: preset.id)` (guarding against stale preset ID if user clicks presets rapidly!).
  4. **`cancelSettingsEdits()`** (called on Cancel button AND on `SettingsSheet.onDisappear` when not saved):
     - Restores `providerConfigurationDraft = activeProviderConfiguration`, `selectedProviderPresetID = activeProviderPresetID`, `providerPresetMemory = providerSettingsStore.loadPresetMemory()`, `apiKeyDraft = ""`.
     - Resets `hasSavedAPIKey = hasSavedActiveAPIKey`.
     - If `aiConnectionCheckStatus` was `.failed` for an unsaved draft, resets `aiConnectionCheckStatus = .idle` when draft diverged from active.
  5. **`saveAPIKey() -> Bool`** (`@discardableResult`):
     - Calls `persistAISettingsDraft()` (which validates `endpointURL()`, writes config + presetMemory + `selectedProviderPresetID` to `providerSettingsStore`, saves optional replacement key into `selectedProviderPresetID`'s Keychain slot, promotes draft to `activeProviderConfiguration` / `activeProviderPresetID`, updates `hasSavedActiveAPIKey`, `hasSavedAPIKey`, `aiServiceStatus`).
     - Returns `true` on success, `false` on error (sets `errorMessage` and keeps `SettingsSheet` open so user can fix invalid URL/Model without losing edits).
  6. **`removeAPIKey()`**:
     - Deletes ONLY `selectedProviderPresetID`'s slot via `apiKeyStore.deleteKey(forPresetID: selectedProviderPresetID)`.
     - Clears `apiKeyDraft = ""` and sets `hasSavedAPIKey = false`.
     - **MUST NOT** call `providerConfigurationDraft.endpointURL()` or fail on empty Custom fields!
     - If `selectedProviderPresetID == activeProviderPresetID`: sets `hasSavedActiveAPIKey = false`, resets `aiConnectionCheckStatus = .idle`, and updates `aiServiceStatus` immediately.
     - Shows status toast `"API key removed for \(draftProviderDisplayIdentity.providerName)."`.
  7. **`verifyAIConnectionAsync()`**:
     - Calls `persistAISettingsDraft()` so draft becomes persisted active config and optional pasted key is saved to `selectedProviderPresetID`.
     - Reads key strictly for `selectedProviderPresetID`; if empty, throws `AIClientError.missingAPIKey`.
     - Runs test request with `activeProviderConfiguration`.

#### `Sources/NativeSpeakerApp/SettingsSheet.swift`
- Use `viewModel.draftAIServiceStatus` in `Section("AI Status")`, `viewModel.draftProviderDisplayIdentity` in `ProviderSummaryBlock`, `ProviderConnectionDisclosureLabel`, `Connection Details`, and `APIKeySettingsBlock`.
- In `APIKeySettingsBlock`, clearly name the selected provider:
  - Saved: `"Key saved for \(viewModel.draftProviderDisplayIdentity.providerName)"`
  - Missing: `"No key saved for \(viewModel.draftProviderDisplayIdentity.providerName)"`
- `Cancel` button calls `viewModel.cancelSettingsEdits(); dismiss()`.
- `Save` button calls `if viewModel.saveAPIKey() { dismiss() }`.
- Add `.onAppear { viewModel.beginSettingsSession(); showingConnectionDetails = selectedPreset.requiresManualConnectionDetails }` and `.onDisappear { viewModel.cancelSettingsEdits() }` (note: after a successful `Save`, `activeProvider*` already matches the saved values, so `cancelSettingsEdits()` on disappear is a safe idempotent no-op for saved state while catching Esc-key dismissal cleanly!).

---

### Task 3: `SelectableReadingTextView` Callback Rebinding & Text Scroll Restore

#### `Sources/NativeSpeakerApp/SelectableReadingTextView.swift`
- Add `let documentID: UUID` to `SelectableReadingTextView` (both macOS and iOS `#if` blocks; add `initialScrollFraction: Double = 0` and `onScrollChange: @escaping (Double) -> Void = { _ in }` to the iOS `#elseif` initializer so cross-platform signatures match).
- In macOS `Coordinator`:
  - Change `onSelectionChange`, `onOversizedSelection`, `onScrollChange` from `let` to `var`.
  - Track `var currentDocumentID: UUID`, `var isRestoringScroll = false`, `private var lastReportedFraction: Double?`, `private var pendingScrollSaveWorkItem: DispatchWorkItem?`.
  - In `makeNSView`: set `currentDocumentID = documentID`, observe scroll, and if `revealRequest == nil` restore `initialScrollFraction` with `isRestoringScroll = true` -> restore -> `isRestoringScroll = false`.
  - In `updateNSView`:
    1. Always rebind `onSelectionChange`, `onOversizedSelection`, `onScrollChange`.
    2. If `context.coordinator.currentDocumentID != documentID || textView.string != text`:
       - Cancel any pending scroll save work item so old document's debounced scroll does not leak into the new document!
       - Set `context.coordinator.isRestoringScroll = true`.
       - Clear any previous temporary background highlight.
       - Update `context.coordinator.currentDocumentID = documentID` and `lastReportedFraction = nil`.
       - Replace `textView.string = text` and call `textView.applyReaderStyle()`.
       - Check if `revealRequest?.documentID == documentID`:
         - If YES: set `isRestoringScroll = false` and let `reveal(...)` scroll to the anchor range (do NOT overwrite with `initialScrollFraction`).
         - If NO: schedule `DispatchQueue.main.async` to call `restoreScroll(fraction: initialScrollFraction, in: scrollView)` (handle `fraction == 0` too so scroll resets to top!) and then reset `isRestoringScroll = false`.
    3. If `let revealRequest`, call `context.coordinator.reveal(revealRequest, in: textView)` (guarding `revealRequest.documentID == documentID`).
  - In `scrollViewDidScroll`:
    - Return immediately if `isRestoringScroll` is `true`.
    - Compute clamped `fraction` in `0...1`.
    - Ignore tiny deltas `< 0.005` compared to `lastReportedFraction`, and coalesce writes via a 150ms `DispatchWorkItem` bound to the current `onScrollChange` closure (cancelled on document switch and `deinit`).
  - In `restoreScroll(fraction:in:)`:
    - Ensure layout is valid (`scrollView.documentView?.layoutSubtreeIfNeeded()`), compute `contentHeight = max(0, documentView.frame.height - scrollView.contentSize.height)`, scroll to `NSPoint(x: 0, y: max(0, min(1, fraction)) * contentHeight)`, and call `scrollView.reflectScrolledClipView(scrollView.contentView)`.

---

### Task 4: Document Delete Confirmation & Active Document Highlight

#### `Sources/NativeSpeakerApp/ReaderViewModel.swift`
- Add `func deleteDocument(_ document: ReadingDocument)`:
  - Calls `try repository.deleteDocument(document)`.
  - If `selectedDocument?.id == document.id`, sets `selectedDocument = repository.documents.first`, persists `readingStateStore.saveLastSelectedDocumentID(selectedDocument?.id)`, and calls `clearSelection()`.
  - Calls `showStatus("Removed \"\(document.title)\" from Library.", systemImage: "trash")`.
- Update `deleteSelectedDocument()` to delegate to `deleteDocument(selectedDocument)`.

#### `Sources/NativeSpeakerApp/ReaderPane.swift`
- Pass `documentID: document.id` to `SelectableReadingTextView`.
- In `ReaderHeader`:
  - Add `@State private var pendingDocumentDeletion: ReadingDocument?`.
  - Clicking `Delete` sets `pendingDocumentDeletion = document`.
  - Attach `.confirmationDialog("Delete this document?", ...)`:
    - Destructive button `"Delete Document"` -> `viewModel.deleteDocument(doc)`.
    - Cancel button `"Cancel"`.
    - Message: `"This removes \"\(doc.title)\" from your Library. Saved History and Favorites will remain."`

#### `Sources/NativeSpeakerApp/LibrarySidebar.swift`
- Add `@State private var pendingDocumentDeletion: ReadingDocument?`.
- Route `.onDelete` AND add a `.contextMenu` `"Delete Document"` action on `DocumentRow` to set `pendingDocumentDeletion = document` instead of deleting immediately without confirmation.
- Attach the exact same `.confirmationDialog("Delete this document?", ...)` calling `viewModel.deleteDocument(doc)`.
- Add `.listRowBackground(viewModel.selectedDocument?.id == document.id ? Color.accentColor.opacity(0.12) : Color.clear)` to `DocumentRow` for visual parity with `FavoriteSidebarRow`.

---

### Task 5: Zero-UI-Risk Bonus Fixes

#### 5A. Async Explain Concurrency & Stale-Document Guard (`ReaderViewModel.swift`)
- At the top of `explainSelectionAsync()`:
  - `guard !isExplaining else { return }`
  - Capture immutable snapshot before any `await`:
    - `targetDocument = selectedDocument`
    - `targetSelection = trimmed`
    - `targetContext = surroundingContext`
    - `targetAnchor = currentSourceAnchor`
    - `targetPresetID = activeProviderPresetID`
    - `targetConfiguration = activeProviderConfiguration`
    - `usesPreview = aiServiceStatus.usesPreviewExplanations`
- Read API key via `apiKeyStore.readKey(forPresetID: targetPresetID) ?? ""` (when `!usesPreview`).
- Build client from `(usesPreview ? previewAIClient : OpenAIResponsesClient(configuration: targetConfiguration))`.
- After `await` succeeds:
  - Record lookup against **`targetDocument`** (never `self.selectedDocument`!).
  - Define `isStillViewingTarget = (self.selectedDocument?.id == targetDocument?.id) && (self.selectedText.trimmingCharacters(in: .whitespacesAndNewlines) == targetSelection)`.
  - Only if `isStillViewingTarget`: set `explanation = result`, `historyDetailPrefersFavoritesFilter = false`, `historyDetailItemID = nil`, `latestSavedLookup = savedLookup`.
  - Always show status `"Explanation saved to History."`.
- In `catch`: only set `explanationFailure` (diagnosed against `targetConfiguration`) if `isStillViewingTarget`.

#### 5B. `ReadingDocument.textMetrics` Caching (`Sources/NativeSpeakerCore/Models.swift`)
- Add explicit `CodingKeys` to `ReadingDocument` containing ONLY the 8 persisted fields (`id`, `title`, `kindRawValue`, `fileName`, `textContent`, `createdAt`, `updatedAt`, `readingProgress`).
- Add `private var cachedTextMetrics: TextMetrics?`.
- Add `didSet { cachedTextMetrics = nil }` on `textContent`.
- Implement `public var textMetrics: TextMetrics` to return `cachedTextMetrics` if available, otherwise compute `TextMetrics.analyze(textContent)`, store in `cachedTextMetrics`, and return it.

#### 5C. Stale Settings Hint Copy (`Sources/NativeSpeakerApp/ContentView.swift`)
- Replace `"Settings: manage the OpenAI API key and connection check."` and `"Manage the OpenAI API key and connection check."` with `"Settings: manage AI provider settings, API keys, and connection check."` and `"Manage AI provider presets, API keys, and connection check."`.

---

### Task 6: Lightweight Documentation Cadence & Public Path Hygiene

1. **`AGENTS.md` & `LOOP.md`**:
   - Specify lightweight doc cadence:
     - Every meaningful round: `STATE.md` (concise handoff card) + `Docs/maintenance-log.md`.
     - Only when user-facing behavior/workflows change: `README.md` and `Docs/manual-app-smoke-test.md`.
     - Only on major visual milestones: `Docs/dashboard.html` (and screenshots in `Docs/assets/`).
   - Never write hardcoded macOS user home directory paths into tracked docs.
2. **`Docs/dashboard.html`**:
   - ONLY replace the hardcoded local `cd ... &&` prefix in the hero command block (line 949) with repo-relative `Scripts/verify-round.sh --no-ai-validation`. Do NOT touch the 2,400-line history data.
3. **`STATE.md`**:
   - Slim into a clean handoff card (<120 lines): Current Snapshot (R82, tag `r82-trust-safety-hotfix`, relative path `dist/MurMur Reader.app`), Standard Commands, Key Guardrails, and Next Candidate Tasks:
     1. Send R82 GitHub/CLI quickstart to first technical friend tester and collect feedback.
     2. R83: Left sidebar book-grouped collapsible Favorites (with orphaned-favorites fallback) + PDF page-scoped context extraction.
     3. R84: Dedicated Bookshelf view (use `/plan` after collecting external tester feedback).
4. **`Docs/maintenance-log.md`**: Prepend concise R82 entry.
5. **`Docs/manual-app-smoke-test.md`**: Add verification steps for per-preset key isolation, Settings Cancel rollback, Document Delete confirmation, and switching between two scrolled text documents.

---

## 3. Mandatory TDD Test Cases (`Sources/NativeSpeakerCoreChecks/main.swift`)

Write these checks FIRST (using an in-memory `InMemoryKeychainStore: KeychainStoring` mock — NEVER touch real macOS Keychain):

1. `providerAPIKeyStoreIsolatesKeysByPreset`:
   - Saving `"sk-openai-test"` for `"openai"` returns it for `"openai"` and returns `nil` for `"deepseek"`, `"kimi-moonshot"`, `"openai-compatible-custom"`.
   - Saving `"sk-kimi-test"` for `"kimi-moonshot"` keeps both independent; deleting `"openai"` leaves `"kimi-moonshot"` intact.
2. `providerAPIKeyStoreMigratesLegacyKeyOnceToActivePreset`:
   - Seed legacy `"openai-api-key"` = `"sk-legacy-kimi"`.
   - Call `migrateLegacyKeyIfNeeded(activePresetID: "kimi-moonshot")` -> returns `true`.
   - `"kimi-moonshot"` reads `"sk-legacy-kimi"`; legacy `"openai-api-key"` is deleted (`nil`); `"openai"` and `"deepseek"` read `nil`.
   - Calling `migrateLegacyKeyIfNeeded(activePresetID: "deepseek")` afterwards returns `false` and `"deepseek"` stays `nil`.
3. `providerAPIKeyStorePreservesLegacyKeyIfMigrationSaveFails`:
   - Failing store throws on `save`; verify `migrateLegacyKeyIfNeeded` throws AND legacy `"openai-api-key"` is NOT deleted.
4. `providerAPIKeyStoreRejectsEmptyOrWhitespaceKey`:
   - `saveKey("   \n ", forPresetID: "openai")` throws `AIClientError.missingAPIKey`.
5. `readingDocumentCachesTextMetricsAndPreservesCodableFormat`:
   - Verify `textMetrics` counts match initial text, update accurately when `textContent` is mutated, and JSON encoding/decoding round-trips with only the original 8 keys (no `cachedTextMetrics` key in serialized JSON).
6. `readingStateStoreKeepsIndependentTextScrollFractions`:
   - Two different document UUIDs store and restore independent clamped scroll fractions (`0.0...1.0`).

---

## 4. Verification, Packaging & Git Closure Checklist

Run all commands in order and record exact outputs in the final report:

```sh
swift build
swift run NativeSpeakerCoreChecks
swift run NativeSpeakerExplainQualityChecks
swift run NativeSpeakerSmokeTests
Scripts/verify-round.sh --no-ai-validation
NSR_CREATE_DESKTOP_ALIAS=1 Scripts/package-macos-app.sh
codesign --verify --deep --strict "dist/MurMur Reader.app"
stat -f "%Sm %N" "dist/MurMur Reader.app"
```

- Confirm zero hardcoded local home paths remain in tracked docs: `git grep -n '/Users/' -- '*.md' 'Docs/*.html' ':!Docs/r82-trust-safety-blueprint.md'` returns nothing.
- Confirm `dist/MurMur Reader.app` timestamp is newer than the latest source edit.
- Commit all R82 changes (including `Docs/r82-trust-safety-blueprint.md`), tag `r82-trust-safety-hotfix`, and push `origin main --tags`.
- If the same compile or test failure persists after 2 fix attempts, STOP immediately and report the exact root cause without loosening any assertion.

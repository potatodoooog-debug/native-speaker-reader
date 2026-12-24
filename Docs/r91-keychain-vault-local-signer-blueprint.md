# R91 Zero-Prompt Keychain Vault, Non-Destructive Deny Recovery & Local Persistent Signer — Zero-Ambiguity Implementation Blueprint

- **Round**: R91 (`r91-keychain-vault-local-signer`)
- **Recommended Executor Model**: **Gemini Helium (High)**
- **App Version Target**: `0.48.0` build `48` (updated in `Scripts/package-macos-app.sh` and `ReaderViewModel.swift` fallback)
- **Swift Language & Tooling Guardrail**: Swift 6.0 strict concurrency + `.enableUpcomingFeature("ExistentialAny")` (`any Error`, `Sendable`, `@MainActor`); zero third-party dependencies.
- **Visual Temperament & Frontend Craft Standard**:
  - Calm Native macOS Security & Trust — inspired by Apple Passwords, Safari Privacy, and Raycast Settings: security state is communicated calmly, truthfully, and non-alarmingly. A locked/unaccepted Keychain prompt NEVER disguises itself as "all your keys vanished", and enabling permanent seamless update signing takes a single self-explanatory click inside `Settings > General > Updates`.
  - **Strict Frontend Craft Guardrails (`make-interfaces-feel-better` + `emil-design-eng`)**:
    1. **Truthful State Hierarchy (Never Fake-Wipe Saved Keys)**: configured provider indicators (`key.fill` in sidebar, `Keychain Locked` amber pill on active/selected preset, `Explain ⌘↩` primary action in `FloatingSelectionPill`) MUST remain intact whenever Keychain authorization is denied (`-25293` / `-128` / `-25308`). Never collapse `isKeychainAccessDenied` into `Needs Key` / `.missingKey`.
    2. **Compact, Scannable Recovery Banner**: the amber `KeychainLockedBanner` in `ExplanationPanel` and `Settings > Models / Voice` uses calm `Color.orange.opacity(0.08)` fill + `0.5pt` stroke (`cornerRadius: 10–12, style: .continuous`), crisp 2-line Chinese guidance (`"已保存的 API Key 未丢失"` + `"请点击弹窗最左侧『始终允许』"`), and one clear action button (`重新授权并精讲` / `重新授权解锁`) with zero text clipping at both `1320pt` and `720pt` half-screen widths.
    3. **Motion Restraint & Layout Stability**: banner appearance/disappearance uses short `.easeOut(duration: 0.16)` (`nil` when `accessibilityReduceMotion` is enabled), and `Settings > General > Updates` fits cleanly inside `SettingsSheet` (`680×540` min, `720×640` ideal) in both Light and Dark appearances without awkward vertical overflow.
- **Locked Product & Architecture Decisions (from `/grill-me` alignment)**:
  1. **R91 Scope Focused Strictly on Keychain + Local Persistent Signing Closure**:
     - Solve the multi-popup Keychain storm, the "Deny makes all APIs look wiped" trap, and post-update re-signing prompts end-to-end in R91 (`0.48.0` build `48`).
     - Record the full architectural review's follow-up milestones (**R92**: `Library.json` metadata/text/history split + corruption recovery alert + PDF page-internal highlight jump + Markdown notes export; **R93**: SSE streaming for Follow-up & progressive Explain + word/phrase vs sentence adaptive coaching prompt + `ReaderViewModel`/`ExplanationPanel` modularization + `Docs/dashboard.html` visual refresh) in `STATE.md` `Next Candidate Tasks` without mixing storage schema changes into R91.
  2. **Single Consolidated Keychain Vault (`api-keys-vault.v1`) + Safe One-Time Migration**:
     - Consolidate all 11 provider API keys (`api-key.<presetID>`), legacy `openai-api-key`, and all 4 online speech dedicated keys (`speech-api-key.<engineID>`) into **ONE single encrypted Keychain JSON entry** (`account = "api-keys-vault.v1"`, service `"NativeSpeakerReader"` unchanged).
     - Physical popup ceiling drops from `5–15` consecutive popups down to **at most `1`**.
     - Safe migration rule (**read → write new vault → then delete migrated legacy item**): during first on-demand unlock, only delete a legacy scattered account AFTER its secret has been successfully merged and persisted into `api-keys-vault.v1`. If the user clicks Cancel/Deny midway, keep every unmigrated legacy account untouched so zero keys can ever be lost.
     - Safe write rule (**never blind-overwrite a locked vault**): before saving or deleting a single provider/speech key, if `api-keys-vault.v1` already exists in Keychain (or legacy items remain unmigrated) and the vault is not yet unlocked in memory, unlock & merge first; if the user clicks Deny on that unlock, abort the write and surface the Keychain-locked diagnostic rather than overwriting other providers' keys.
  3. **Zero-Prompt Cold Start, Book Switching & Settings Browsing (`0` Decrypt Calls)**:
     - Persist a **strictly non-secret boolean index** at `<FileStore>/ConfiguredAPIKeysIndex.json` recording ONLY which provider preset IDs and speech engine IDs currently have saved keys (ZERO secret characters, ZERO key prefixes/lengths/hashes).
     - On cold start (`bootstrapIndexWithoutPrompting`), combine `ConfiguredAPIKeysIndex.json` with non-decrypting Keychain attribute probes (`SecItemCopyMatching` with `kSecReturnAttributes: true` and **NO `kSecReturnData`**, which never decrypts secret payloads and never triggers a macOS password prompt) so even the very first launch after upgrading from `0.47.0` lights up all saved provider badges with **0 popups**.
     - Cache the unlocked `APIKeyVaultPayload` in process memory (`APIKeyVaultStore`, `NSLock`-protected) for the current app session (cleared automatically when the app exits).
     - **Settings 24h silent `/models` sync guard**: opening `Settings (⌘,)` or clicking providers in the Settings sidebar MUST NOT trigger `autoSyncModelsIfNeeded` unless `apiKeyVaultStore.isUnlockedInMemory == true`. Manual clicks on `Sync`, `Test & Activate`, `Explain ⌘↩`, `追问笔记`, or online `Listen` (cache miss) unlock on demand.
  4. **In-Place Non-Destructive Recovery When User Clicks "Deny"**:
     - Distinguish `KeychainError.isAccessDenied(error)` (`errSecAuthFailed = -25293`, `errSecUserCanceled = -128`, `errSecInteractionNotAllowed = -25308`) from `errSecItemNotFound (-25300)`.
     - On denial: set `viewModel.isKeychainAccessDenied = true`, keep `savedPresetIDsWithKeys` and `hasSavedActiveAPIKey` intact, keep `FloatingSelectionPill` showing **`Explain ⌘↩`** (never `Setup AI`), and render a calm amber recovery banner (`钥匙串访问暂未授权（已保存的 API Key 未丢失）` + tip to click `始终允许` on the far left instead of pressing Return on `允许`).
     - Clicking `Explain ⌘↩` again (or clicking `重新授权并精讲` / `重新授权解锁` on the banner) re-requests Keychain unlock once and, when authorized, **immediately executes the pending Explain request in place** without forcing a trip to Settings.
  5. **Zero-Cost Permanent Seamless Update Signing (Both Existing In-App Updaters & New Agent Installs)**:
     - Add `Scripts/setup-local-codesign.sh` using built-in `/usr/bin/openssl` (explicit full path to Apple LibreSSL so Homebrew OpenSSL 3.x PKCS#12 incompatibilities never occur), `/usr/bin/security`, and `/usr/bin/codesign` to create an idempotent 10-year self-signed code-signing identity `"MurMur Reader Local Signer"` in `login.keychain-db` and optionally atomically re-sign `dist/MurMur Reader.app` via a fresh staging bundle (`MurMur Reader.signing.app`, brand-new Mach-O inode so Apple Silicon `cs_blobs` never `SIGKILL`s the running process).
     - Upgrade `Scripts/package-macos-app.sh` (`0.48.0` build `48`) to auto-select signing identity in priority order: `Developer ID Application:` → `Apple Development:` → `MurMur Reader Local Signer` → `-` (graceful ad-hoc fallback), and stamp `NSRCodeSigningMode` (`apple-developer` / `local-signer` / `adhoc`) into `Info.plist`.
     - Existing friends upgrading from `0.47.0` via in-app `Update & Relaunch` do **NOT** need Terminal or Agent redeployment: `Settings > General > Updates` shows `升级免密保护` (`Update signing`) with a 1-click **`开启升级免密保护`** button when running an ad-hoc `Local Git build`, executing `Scripts/setup-local-codesign.sh --resign-app` and relaunching in 1 second under the permanent identity.
     - Update `Quick Install` & friend-beta Agent prompts so new installs run `Scripts/setup-local-codesign.sh` during Day-1 setup.
- **Out of Scope (Do NOT implement in R91)**:
  - Splitting `Library.json` / `Texts/` / `History.json`, PDF page-internal highlight geometry, Markdown export, or SSE streaming (recorded in `STATE.md` for R92/R93).
  - Changing `KeychainStore.service` (`"NativeSpeakerReader"`), `BUNDLE_ID` (`"com.elriclee.NativeSpeakerReader"`), or `Application Support` directory name.
  - Adding third-party SwiftPM dependencies or storing plaintext/obfuscated API keys on disk outside macOS Keychain.

---

## 1. Exact File Change List

### New Files
1. `Sources/NativeSpeakerCore/APIKeyVaultStore.swift` — Thread-safe consolidated Keychain vault (`api-keys-vault.v1`), non-secret `ConfiguredAPIKeysIndex` (`ConfiguredAPIKeysIndex.json`), zero-prompt attribute bootstrap, safe one-time legacy scattered-key migration, in-memory session cache, and locked-vault overwrite protection.
2. `Scripts/setup-local-codesign.sh` — Executable (`chmod +x`) idempotent local code-signing certificate setup & atomic new-inode `.app` re-signing script using `/usr/bin/openssl`, `/usr/bin/security`, and `/usr/bin/codesign`.

### Modified Code Files (`NativeSpeakerCore`)
3. `Sources/NativeSpeakerCore/KeychainStore.swift` —
   - Add `isAuthorizationDenied: Bool` and `public static func isAccessDenied(_ error: any Error) -> Bool` to `KeychainError`.
   - Add `func containsItem(account: String) throws -> Bool` to `KeychainStoring` (implemented in `KeychainStore` via `SecItemCopyMatching` with `kSecReturnAttributes: true` and NO `kSecReturnData`, zero decrypt prompts) + `replace(_ value: String, account: String) throws` (`SecItemDelete` + `SecItemAdd` so updated vault adopts the current binary's code-signing ACL).
   - Keep `kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly` strictly on `SecItemAdd` (remove from lookup/delete match query).
   - Add `public static let consolidatedVaultV1 = "api-keys-vault.v1"` to `NativeSpeakerKeychainAccount`.
4. `Sources/NativeSpeakerCore/ProviderAPIKeyStore.swift` — Back `ProviderAPIKeyStore` with `APIKeyVaultStore` while keeping 100% backwards-compatible initializers (`init(secretStore:)` with `indexFileURL: nil, cacheInMemory: false` so isolated unit tests never touch production disk or collide across separate wrapper instances, plus `init(vaultStore:)` for shared session caching in `ReaderViewModel` and default `init()` for CLI validation). Add non-prompting `hasConfiguredKeyWithoutPrompting(forPresetID:activePresetID:) -> Bool`.
5. `Sources/NativeSpeakerCore/SpeechAPIKeyStore.swift` — Back `SpeechAPIKeyStore` with `APIKeyVaultStore` (`init(secretStore:)` and `init(vaultStore:)`), adding non-prompting `hasConfiguredDedicatedKeyWithoutPrompting(for:)` and `effectiveKeyStatusWithoutPrompting(for:activePresetID:)`.
6. `Sources/NativeSpeakerCore/AIProviderDiagnostic.swift` — Classify `KeychainError.isAccessDenied(error)` upfront in `AIProviderDiagnostics.diagnose(_:configuration:presetID:)` with plain-Chinese reassurance (`"钥匙串访问暂未授权"`, `"已保存的 API Key 仍在钥匙串中，并未丢失"`, `"请点击弹窗最左侧『始终允许』"`).
7. `Sources/NativeSpeakerCore/AppUpdater.swift` — Add `LocalCodeSigningStatus` (`appleDeveloper`, `localPersistentSigner`, `adhoc`) and `LocalCodeSigningService` (inspecting signing identities & current `.app` bundle signature, and running `Scripts/setup-local-codesign.sh --resign-app` via `CommandRunning`).
8. `Sources/NativeSpeakerAIValidation/main.swift` — Ensure CLI live validation reads cleanly through the upgraded `ProviderAPIKeyStore` (checking consolidated vault + legacy fallback seamlessly).

### Modified Code Files (`NativeSpeakerApp` & `Scripts`)
9. `Sources/NativeSpeakerApp/AIServiceStatus.swift` — Add `.keychainLocked = "Keychain Locked"` to `ExplanationFailureKind` when `KeychainError.isAccessDenied(error)` is true.
10. `Sources/NativeSpeakerApp/ReaderViewModel.swift` —
    - Instantiate one shared `let apiKeyVaultStore: APIKeyVaultStore` (`cacheInMemory: true`, `indexFileURL: fileStore.rootDirectory.appending(path: "ConfiguredAPIKeysIndex.json")`) passed to both `ProviderAPIKeyStore(vaultStore:)` and `SpeechAPIKeyStore(vaultStore:)`.
    - Replace decrypting startup/document-switch/Settings-open loops with zero-prompt `refreshConfiguredKeyIndicatorsWithoutPrompting()`.
    - Gate `autoSyncModelsIfNeeded(for:)` on `apiKeyVaultStore.isUnlockedInMemory`.
    - Track `@Published private(set) var isKeychainAccessDenied = false` and `@Published private(set) var isAuthorizingKeychain = false`; preserve all configured key badges on denial; implement `authorizeKeychainAccess(resumePendingExplain: Bool)` so re-authorizing from Reader immediately runs pending Explain if text is selected.
    - Expose `codeSigningStatus`, `isEnablingPersistentSigning`, `codeSigningMessage`, and `enablePersistentLocalSigning()` (relaunching cleanly via `DetachedAppRelauncher.relaunchAndTerminate`).
    - Bump fallback version/build strings to `"0.48.0"` / `"48"`.
11. `Sources/NativeSpeakerApp/SettingsComponents.swift` — Add reusable, calm `KeychainLockedBanner` component shared across `ExplanationPanel`, `SettingsModelsTab`, and `SettingsVoiceTab`.
12. `Sources/NativeSpeakerApp/ExplanationPanel.swift` — Show `KeychainLockedBanner` at the top of the `Explain` tab when `viewModel.isKeychainAccessDenied` is true (`重新授权并精讲` when `hasSelection`, `重新授权解锁` otherwise), and avoid showing duplicate raw failure banners for `.keychainLocked` when `KeychainLockedBanner` is already visible.
13. `Sources/NativeSpeakerApp/SettingsModelsTab.swift` — Show `Keychain Locked` amber status pill when `viewModel.isKeychainAccessDenied` is true for a configured preset (preserving `key.fill` indicators in the sidebar), and display `KeychainLockedBanner` above the API Key card.
14. `Sources/NativeSpeakerApp/SettingsVoiceTab.swift` — Show `KeychainLockedBanner` inside online speech settings when `viewModel.isKeychainAccessDenied` is true and preserve configured shared/dedicated key status labels.
15. `Sources/NativeSpeakerApp/SettingsGeneralTab.swift` & `Sources/NativeSpeakerApp/UpdateSheet.swift` — Add `Update signing` (`升级免密保护`) status row and 1-click **`开启升级免密保护`** action in `Settings > General > Updates` (for `Local Git build` when currently `adhoc`), plus context-aware Keychain signing note in `UpdateSheet`.
16. `Scripts/package-macos-app.sh` — Bump `VERSION="0.48.0"` and `BUILD_NUMBER="${NSR_BUILD_NUMBER:-48}"`, auto-resolve signing identity (`Developer ID Application:` → `Apple Development:` → `MurMur Reader Local Signer` → `-`), stamp `NSRCodeSigningMode` into `Info.plist`, and print the active signing mode clearly.

### Tests (`NativeSpeakerCoreChecks`)
17. `Sources/NativeSpeakerCoreChecks/main.swift` — Extend `InMemoryKeychainStore` with `containsItem(account:)`, `simulateAccessDenied`, `decryptReadCallCount`, and `attributeProbeCallCount`, and add **6 deterministic TDD checks** covering zero-prompt cold start, safe one-time scattered-key consolidation & cleanup, mid-migration/read Deny badge & unread-key preservation, locked-vault overwrite prevention on save/delete, plain-Chinese Keychain-denied diagnostics, and `LocalCodeSigningService` identity priority & `--resign-app` execution.

### Documentation (Lightweight Cadence + `0.48.0` Sync + Roadmap Memory)
18. `STATE.md` — Update snapshot to R91 (`0.48.0` build `48`, tag `r91-keychain-vault-local-signer`) and record R92 & R93 architectural review tasks under `Next Candidate Tasks`.
19. `Docs/maintenance-log.md` — Prepend concise R91 log entry.
20. `README.md`, `Docs/manual-app-smoke-test.md`, `Docs/technical-tester-quickstart.md`, `Docs/friend-beta-test-guide.md`, `Docs/friend-beta-handoff-message.md` — Sync version `0.48.0` build `48`, include `Scripts/setup-local-codesign.sh` in new Agent Quick Install commands, and document in-app 1-click `开启升级免密保护` (`Settings > General > Updates`) for existing friends upgrading via `Update & Relaunch`.

---

## 2. Interface Contracts & Exact Behavior

### Component 1: `KeychainStore.swift` & `APIKeyVaultStore.swift`

#### `Sources/NativeSpeakerCore/KeychainStore.swift`
```swift
import Foundation
import Security

public enum KeychainError: Error, LocalizedError, Equatable, Sendable {
    case unexpectedStatus(OSStatus)
    case invalidData

    public var isAuthorizationDenied: Bool {
        switch self {
        case .unexpectedStatus(let status):
            status == errSecAuthFailed
                || status == errSecUserCanceled
                || status == errSecInteractionNotAllowed
        case .invalidData:
            false
        }
    }

    public static func isAccessDenied(_ error: any Error) -> Bool {
        (error as? KeychainError)?.isAuthorizationDenied == true
    }

    public var errorDescription: String? {
        switch self {
        case .unexpectedStatus(let status):
            if isAuthorizationDenied {
                return "Keychain access was not authorized (status \(status))."
            }
            return "Keychain operation failed with status \(status)."
        case .invalidData:
            return "The saved Keychain data is invalid."
        }
    }
}

public protocol KeychainStoring: Sendable {
    func save(_ value: String, account: String) throws
    func read(account: String) throws -> String?
    func delete(account: String) throws
    func containsItem(account: String) throws -> Bool
}
```

- In `KeychainStore`:
  - `lookupQuery(account: String) -> [String: Any]` uses ONLY:
    ```swift
    [
        kSecClass as String: kSecClassGenericPassword,
        kSecAttrService as String: service,
        kSecAttrAccount as String: account
    ]
    ```
  - `containsItem(account: String) throws -> Bool`:
    ```swift
    var query = lookupQuery(account: account)
    query[kSecMatchLimit as String] = kSecMatchLimitOne
    query[kSecReturnAttributes as String] = true
    var result: AnyObject?
    let status = SecItemCopyMatching(query as CFDictionary, &result)
    if status == errSecItemNotFound {
        return false
    }
    if status == errSecSuccess {
        return true
    }
    // Even if an unexpected non-decrypt status occurs, surface it cleanly
    throw KeychainError.unexpectedStatus(status)
    ```
  - `save(_ value: String, account: String) throws`:
    - For `account == NativeSpeakerKeychainAccount.consolidatedVaultV1`: perform `SecItemDelete(lookupQuery(account: account) as CFDictionary)` (tolerating `errSecSuccess` or `errSecItemNotFound`), then `SecItemAdd` with `lookupQuery` + `kSecValueData: data` + `kSecAttrAccessible: kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly` so the consolidated vault item ALWAYS carries the current executable's code-signing ACL (`MurMur Reader Local Signer` / `Developer ID` / current build). (If `SecItemDelete` returns an unexpected error other than `errSecItemNotFound`, fall back to `SecItemUpdate` and throw on non-success so `failOnSave` mocks and permission errors still throw deterministically.)
  - `NativeSpeakerKeychainAccount`:
    ```swift
    public static let consolidatedVaultV1 = "api-keys-vault.v1"
    ```

#### `Sources/NativeSpeakerCore/APIKeyVaultStore.swift`
```swift
import Foundation

public struct APIKeyVaultPayload: Codable, Equatable, Sendable {
    public var version: Int
    public var providerKeysByPresetID: [String: String]
    public var speechKeysByEngineID: [String: String]

    public init(
        version: Int = 1,
        providerKeysByPresetID: [String: String] = [:],
        speechKeysByEngineID: [String: String] = [:]
    ) {
        self.version = version
        self.providerKeysByPresetID = providerKeysByPresetID
        self.speechKeysByEngineID = speechKeysByEngineID
    }
}

public struct ConfiguredAPIKeysIndex: Codable, Equatable, Sendable {
    public static let fileName = "ConfiguredAPIKeysIndex.json"

    public var configuredProviderPresetIDs: Set<String>
    public var configuredSpeechEngineIDs: Set<String>
    public var legacyMigrationCompleted: Bool

    public init(
        configuredProviderPresetIDs: Set<String> = [],
        configuredSpeechEngineIDs: Set<String> = [],
        legacyMigrationCompleted: Bool = false
    ) {
        self.configuredProviderPresetIDs = configuredProviderPresetIDs
        self.configuredSpeechEngineIDs = configuredSpeechEngineIDs
        self.legacyMigrationCompleted = legacyMigrationCompleted
    }
}
```

`public final class APIKeyVaultStore: @unchecked Sendable`:
- Properties protected by `private let lock = NSLock()`:
  - `private let secretStore: any KeychainStoring`
  - `private let indexFileURL: URL?` (`nil` in isolated unit tests -> zero disk writes; `<FileStore>/ConfiguredAPIKeysIndex.json` in real app)
  - `private let cacheInMemory: Bool` (`true` in `ReaderViewModel`, `false` in legacy unshared wrapper `init(secretStore:)`)
  - `private var unlockedPayload: APIKeyVaultPayload?`
  - `private var cachedIndex: ConfiguredAPIKeysIndex`
  - `private var hasBootstrappedIndex = false`
  - `private var lastAccessDenied = false`
- Public methods:
  1. `public var isUnlockedInMemory: Bool`
  2. `public var isAccessDenied: Bool`
  3. `@discardableResult public func bootstrapIndexWithoutPrompting(activePresetID: String) -> ConfiguredAPIKeysIndex`:
     - Loads `ConfiguredAPIKeysIndex.json` if `indexFileURL` exists on disk.
     - Probes `secretStore.containsItem(account:)` (**0 decrypt calls!**) across:
       - `NativeSpeakerKeychainAccount.consolidatedVaultV1` (if `false` AND no legacy items exist anywhere, clears stale `configuredProviderPresetIDs` / `configuredSpeechEngineIDs` so an externally wiped Keychain doesn't show ghost keys!)
       - `NativeSpeakerKeychainAccount.openAIAPIKey` (if `true`, adds resolved `activePresetID` to `configuredProviderPresetIDs` and sets `legacyMigrationCompleted = false`)
       - Each `preset` in `AIProviderPreset.all`: `api-key.<preset.id>` (if `true`, adds `preset.id` to `configuredProviderPresetIDs` and sets `legacyMigrationCompleted = false`)
       - Each online `engine` in `SpeechEngineKind.allCases where engine.isOnline`: `speech-api-key.<engine.rawValue>` (if `true`, adds `engine.rawValue` to `configuredSpeechEngineIDs` and sets `legacyMigrationCompleted = false`)
     - Persists updated `ConfiguredAPIKeysIndex` (when `indexFileURL != nil`) and returns it.
  4. `@discardableResult public func unlockAndMigrateIfNeeded(activePresetID: String = AIProviderPreset.openAI.id) throws -> APIKeyVaultPayload`:
     - Fast path: if `cacheInMemory`, `let unlockedPayload`, and `cachedIndex.legacyMigrationCompleted`: clears `lastAccessDenied = false` and returns `unlockedPayload` with **0 Keychain calls**.
     - Reads `consolidatedVaultV1` via `secretStore.read(account:)` if `try secretStore.containsItem(account: consolidatedVaultV1)` is true:
       - Decodes `APIKeyVaultPayload` (trimming empty values).
       - If `read` throws an error where `KeychainError.isAccessDenied(error)`: sets `lastAccessDenied = true` (preserving `cachedIndex`!) and rethrows.
     - Scans legacy accounts via `secretStore.containsItem(account:)`:
       - `openai-api-key` -> target preset is resolved `activePresetID`
       - `api-key.<preset.id>` -> target preset is `preset.id`
       - `speech-api-key.<engine.rawValue>` -> target speech engine is `engine.rawValue`
       - For each existing legacy account:
         - Calls `try secretStore.read(account: legacyAccount)`.
         - If `read` throws `KeychainError.isAccessDenied`:
           - If any earlier legacy keys WERE already read in this pass, saves the partial merged `payload` into `consolidatedVaultV1` and deletes ONLY those already-saved legacy accounts so progress is preserved without data loss.
           - Sets `lastAccessDenied = true` and rethrows the error (**leaving unread legacy accounts untouched!**).
         - If non-empty secret read: inserts into `payload` ONLY if that slot in `payload` is currently empty (so newer vault values win, while legacy values fill unmigrated slots), and appends `legacyAccount` to `migratedLegacyAccounts`.
         - If empty/nil: appends `legacyAccount` to `migratedLegacyAccounts` for cleanup.
     - If `!migratedLegacyAccounts.isEmpty`:
       - Writes `payload` JSON to `NativeSpeakerKeychainAccount.consolidatedVaultV1` via `try secretStore.save(...)`.
       - **ONLY AFTER `save` succeeds**, calls `try? secretStore.delete(account:)` for each account in `migratedLegacyAccounts`.
     - Updates `cachedIndex` from `payload` (`configuredProviderPresetIDs = Set(payload.providerKeysByPresetID.keys)`, `configuredSpeechEngineIDs = Set(payload.speechKeysByEngineID.keys)`, `legacyMigrationCompleted = true`), persists `ConfiguredAPIKeysIndex.json`, stores `unlockedPayload = cacheInMemory ? payload : nil`, clears `lastAccessDenied = false`, and returns `payload`.
  5. Read / Write / Delete APIs:
     - `readProviderKey(forPresetID: String, activePresetID: String = AIProviderPreset.openAI.id) throws -> String?`
     - `saveProviderKey(_ value: String, forPresetID: String, activePresetID: String = AIProviderPreset.openAI.id) throws`
     - `deleteProviderKey(forPresetID: String, activePresetID: String = AIProviderPreset.openAI.id) throws`
     - `readDedicatedSpeechKey(for engine: SpeechEngineKind, activePresetID: String = AIProviderPreset.openAI.id) throws -> String?`
     - `saveDedicatedSpeechKey(_ value: String, for engine: SpeechEngineKind, activePresetID: String = AIProviderPreset.openAI.id) throws`
     - `deleteDedicatedSpeechKey(for engine: SpeechEngineKind, activePresetID: String = AIProviderPreset.openAI.id) throws`
     - `@discardableResult migrateLegacyOpenAIKeyIfNeeded(activePresetID: String) throws -> Bool` (maintains exact compatibility with `ProviderAPIKeyStore.migrateLegacyKeyIfNeeded(activePresetID:)` tests!).
     - **Critical Overwrite Guard**: in `saveProviderKey`, `deleteProviderKey`, `saveDedicatedSpeechKey`, and `deleteDedicatedSpeechKey`, ALWAYS call `var payload = try unlockAndMigrateIfNeeded(activePresetID: activePresetID)` FIRST! If `consolidatedVaultV1` or legacy items exist and the user denies Keychain access, `unlockAndMigrateIfNeeded` throws BEFORE `secretStore.save` runs, guaranteeing **zero overwrite of locked keys**! When the resulting `payload` has zero provider keys AND zero speech keys, delete `consolidatedVaultV1` (`try secretStore.delete(account: consolidatedVaultV1)`); otherwise encode and save `payload` to `consolidatedVaultV1`, then update `unlockedPayload` and `cachedIndex`.

---

### Component 2: Local Persistent Code Signing (`Scripts/setup-local-codesign.sh`, `Scripts/package-macos-app.sh`, `AppUpdater.swift`)

#### `Scripts/setup-local-codesign.sh` (Executable `0755`)
- Accepts optional flags:
  - `--check-only`: exits `0` and prints resolved persistent identity name if one exists, or exits `1` if only ad-hoc is available (never prompts).
  - `--resign-app <path/to/MurMur Reader.app>`: after ensuring persistent identity exists, re-signs the specified `.app` bundle via a fresh-inode staging copy (`<parent>/MurMur Reader.signing.app`), updates `Info.plist` `:NSRCodeSigningMode` (`apple-developer` or `local-signer`), verifies `codesign --verify --deep --strict`, and atomically swaps it into `<path/to/MurMur Reader.app>`.
- Exact certificate creation steps (when no `Developer ID Application:`, `Apple Development:`, or `MurMur Reader Local Signer` identity exists in `security find-identity -v -p codesigning`):
  1. Resolve login keychain path:
     ```sh
     LOGIN_KEYCHAIN="$(/usr/bin/security login-keychain | tr -d '[:space:]"')"
     if [[ -z "$LOGIN_KEYCHAIN" || ! -f "$LOGIN_KEYCHAIN" ]]; then
       LOGIN_KEYCHAIN="$HOME/Library/Keychains/login.keychain-db"
     fi
     ```
  2. Create `0700` temp workspace `TMP_DIR="$(mktemp -d "${TMPDIR:-/tmp}/nsr-codesign.XXXXXX")"` with `trap 'rm -rf "$TMP_DIR"' EXIT`.
  3. Generate `CN = MurMur Reader Local Signer` (`RSA 2048`, `SHA-256`, `-days 3650`, `basicConstraints = critical,CA:FALSE`, `keyUsage = critical,digitalSignature`, `extendedKeyUsage = critical,codeSigning`) via **`/usr/bin/openssl`**.
  4. Package ephemeral `.p12` with random password via **`/usr/bin/openssl pkcs12 -export`** and import via:
     ```sh
     /usr/bin/security import "$TMP_DIR/signer.p12" \
       -k "$LOGIN_KEYCHAIN" \
       -P "$P12_PASS" \
       -T /usr/bin/codesign
     ```
  5. Mark trusted for code signing in user trust settings (triggers 1 macOS user password / Touch ID prompt):
     ```sh
     /usr/bin/security add-trusted-cert \
       -d -r trustRoot -p codeSign \
       -k "$LOGIN_KEYCHAIN" \
       "$TMP_DIR/signer.pem"
     ```
  6. Re-check `/usr/bin/security find-identity -v -p codesigning "$LOGIN_KEYCHAIN"` to confirm `"MurMur Reader Local Signer"` is active.

#### `Scripts/package-macos-app.sh`
- Bump `VERSION="0.48.0"` and `BUILD_NUMBER="${NSR_BUILD_NUMBER:-48}"`.
- Resolve signing identity & mode before writing `Info.plist`:
  1. If `NSR_CODESIGN_IDENTITY` is explicitly set, use it (`NSRCodeSigningMode` = `"adhoc"` when `"-"`, else `"local-signer"` or `"apple-developer"`).
  2. Otherwise inspect `/usr/bin/security find-identity -v -p codesigning 2>/dev/null`:
     - First valid line containing `"Developer ID Application:"` → identity = that 40-hex SHA-1 hash (or full quoted CN), `SIGNING_MODE="apple-developer"`
     - Else first valid line containing `"Apple Development:"` → `SIGNING_MODE="apple-developer"`
     - Else first valid line containing `"MurMur Reader Local Signer"` → `SIGNING_MODE="local-signer"`
     - Else → `CODESIGN_IDENTITY="-"`, `SIGNING_MODE="adhoc"`
- Write `<key>NSRCodeSigningMode</key><string>$SIGNING_MODE</string>` into `Contents/Info.plist`.
- Sign with `codesign --force --sign "$CODESIGN_IDENTITY" "$APP_DIR"` (if signing with a certificate unexpectedly fails in a locked headless session, print a clear warning, update `:NSRCodeSigningMode` to `"adhoc"`, and fall back to `codesign --force --sign - "$APP_DIR"` so packaging NEVER breaks).

#### `LocalCodeSigningService` in `Sources/NativeSpeakerCore/AppUpdater.swift`
```swift
public enum LocalCodeSigningStatus: Equatable, Sendable {
    case appleDeveloper(identitySummary: String)
    case localPersistentSigner(identitySummary: String)
    case adhoc

    public var isPersistentlySigned: Bool {
        switch self {
        case .appleDeveloper, .localPersistentSigner:
            true
        case .adhoc:
            false
        }
    }

    public var settingsDisplayText: String {
        switch self {
        case .appleDeveloper:
            "已开启（Apple 开发者证书，更新免钥匙串弹窗）"
        case .localPersistentSigner:
            "已开启（本机固定签名，更新版本免钥匙串弹窗）"
        case .adhoc:
            "未开启（临时签名，更新重编后可能询问钥匙串密码）"
        }
    }
}
```
- `LocalCodeSigningService(runner: any CommandRunning = ProcessCommandRunner())`:
  - `public static func parsePreferredIdentity(fromFindIdentityOutput output: String) -> (sha1: String, name: String, isAppleDeveloper: Bool)?` — pure static parser unit-tested in `NativeSpeakerCoreChecks` (`Developer ID Application:` > `Apple Development:` > `MurMur Reader Local Signer`).
  - `public func detectCurrentBundleStatus(bundle: Bundle = .main) async -> LocalCodeSigningStatus` — checks `bundle.object(forInfoDictionaryKey: "NSRCodeSigningMode") as? String` AND verifies with `/usr/bin/codesign -dvvv <bundle.bundleURL.path>` (`Signature=adhoc` → `.adhoc`; `Authority=Developer ID...` / `Authority=Apple Development...` → `.appleDeveloper`; `Authority=MurMur Reader Local Signer` → `.localPersistentSigner`).
  - `public func enablePersistentSigning(repoRoot: URL, appBundleURL: URL) async throws -> AppUpdateApplyResult` — runs `/bin/bash` `["Scripts/setup-local-codesign.sh", "--resign-app", appBundleURL.path]` in `repoRoot` with `timeoutSeconds: 120`, returning `.readyToRelaunch(appBundleURL: appBundleURL)` on exit code `0`, or throwing a user-friendly `AppUpdateError` (detecting user cancellation cleanly if stderr contains `"User canceled"` or `"errSecUserCanceled"`).

---

### Component 3: UI & ViewModel Recovery Flow (`NativeSpeakerApp`)

#### `KeychainLockedBanner` in `Sources/NativeSpeakerApp/SettingsComponents.swift`
```swift
struct KeychainLockedBanner: View {
    let actionTitle: String
    let isAuthorizing: Bool
    let onAuthorize: () -> Void
    ...
}
```
- Visual layout:
  - Leading `Image(systemName: "lock.shield.fill")` in `.orange`.
  - `VStack(alignment: .leading, spacing: 3)`:
    - Title (`.subheadline.weight(.semibold)`): `"钥匙串访问暂未授权（已保存的 API Key 未丢失）"`
    - Detail (`.caption`, `.secondary`, `fixedSize(horizontal: false, vertical: true)`): `"在系统密码框输入 Mac 开机密码后，请点击弹窗最左侧「始终允许」（直接按回车「允许」仅当次有效）。"`
  - Trailing or bottom-aligned `.borderedProminent` `.tint(.teal)` `.controlSize(.small)` button showing `ProgressView().controlSize(.mini)` while `isAuthorizing`, else `Label(actionTitle, systemImage: "key.fill")`.
  - Container: `.padding(12)`, `Color.orange.opacity(0.08)` in `RoundedRectangle(cornerRadius: 10, style: .continuous)`, `0.5pt` `Color.orange.opacity(0.32)` stroke.

#### `SettingsGeneralTab.swift` (`Updates` Card)
- Below `Status` in `Updates` `SettingsCard`, add:
  - `SettingsKeyValueRow(label: "Update signing", value: viewModel.codeSigningStatus.settingsDisplayText)`
  - When `!viewModel.codeSigningStatus.isPersistentlySigned`, and `case .localGitRepository = viewModel.updateInstallationMode`:
    - Render a subtle callout strip inside the `Updates` card explaining:
      `"开启后将在本机钥匙串生成固定签名证（需输入 1 次 Mac 开机密码），后续每次 Update & Relaunch 更新版本均不再弹钥匙串密码框。"`
      alongside button **`开启升级免密保护`** (showing `"正在配置签名..."` spinner while `viewModel.isEnablingPersistentSigning` is true, plus calm inline `viewModel.codeSigningMessage` if canceled/errored).

---

## 3. Mandatory TDD Test Cases (`Sources/NativeSpeakerCoreChecks/main.swift`)

Extend `InMemoryKeychainStore` with:
- `var simulateAccessDenied = false` (when `true`, `read(account:)` throws `KeychainError.unexpectedStatus(errSecAuthFailed)`, while `containsItem(account:)` STILL succeeds without throwing — matching real macOS Keychain where item attribute existence checks do NOT decrypt or prompt!)
- `private(set) var decryptReadCallCount = 0` (incremented ONLY inside `read(account:)`)
- `private(set) var attributeProbeCallCount = 0` (incremented inside `containsItem(account:)`)

Write these **6 new deterministic TDD checks FIRST** (using `makeTemporaryRoot()` temp dirs, `InMemoryKeychainStore`, and `StubCommandRunner` — **ZERO real Keychain, ZERO real `security`/`openssl` execution, ZERO production Application Support writes!**):

1. `apiKeyVaultColdStartAndSettingsCheckTriggerZeroDecryptReads`:
   - Seeds legacy `api-key.deepseek`, `api-key.gemini`, and `speech-api-key.xaiGrok` in `InMemoryKeychainStore`.
   - Instantiates `APIKeyVaultStore(secretStore: keychain, fileStore: tempFileStore, cacheInMemory: true)` and calls `bootstrapIndexWithoutPrompting(activePresetID: "deepseek")`.
   - Asserts `keychain.decryptReadCallCount == 0` (**zero password prompts on cold start!**), `configuredProviderPresetIDs == ["deepseek", "gemini"]`, `configuredSpeechEngineIDs == ["xaiGrok"]`, and `ConfiguredAPIKeysIndex.json` on disk contains zero secret substrings (`"sk-"`, `"AIza"`, `"xai-"`).
2. `apiKeyVaultMigratesLegacyScatteredKeysOnceAndCachesInMemory`:
   - Seeds legacy `openai-api-key` (with `activePresetID = "kimi-moonshot"`), `api-key.deepseek`, `api-key.gemini`, and `speech-api-key.openAI`.
   - Triggers first on-demand `readProviderKey(forPresetID: "deepseek", activePresetID: "kimi-moonshot")`.
   - Asserts all 4 keys are consolidated into `NativeSpeakerKeychainAccount.consolidatedVaultV1`, all 4 legacy accounts are deleted (`containsItem == false`), `ConfiguredAPIKeysIndex.legacyMigrationCompleted == true`, and subsequent calls to `readProviderKey` for `"kimi-moonshot"` / `"gemini"` and `readDedicatedSpeechKey(for: .openAI)` do **NOT** increase `keychain.decryptReadCallCount` (`0` extra Keychain reads due to session cache!).
3. `apiKeyVaultPreservesBadgesAndUnreadLegacyKeysWhenAccessDenied`:
   - Seeds legacy `api-key.deepseek` and `api-key.gemini`, runs `bootstrapIndexWithoutPrompting`, then enables `keychain.simulateAccessDenied = true`.
   - Calls `readProviderKey(forPresetID: "deepseek")`: asserts it throws an error where `KeychainError.isAccessDenied(error) == true`, `vaultStore.isAccessDenied == true`, `bootstrapIndexWithoutPrompting` / `configuredProviderPresetIDs` STILL contains `["deepseek", "gemini"]` (badges NEVER wiped!), and both legacy accounts STILL exist in `keychain`.
   - Sets `keychain.simulateAccessDenied = false` and retries `readProviderKey(forPresetID: "deepseek")`: asserts `vaultStore.isAccessDenied == false`, key returns cleanly, and migration completes.
4. `apiKeyVaultNeverOverwritesExistingLockedVaultOnSaveOrDelete`:
   - Saves `"sk-deepseek-1"` (`deepseek`) and `"AIza-gemini-2"` (`gemini`) into a consolidated vault.
   - Creates a fresh `APIKeyVaultStore` (simulating a new app launch before unlock) with `keychain.simulateAccessDenied = true`.
   - Attempts `saveProviderKey("sk-openai-3", forPresetID: "openai")` and `deleteProviderKey(forPresetID: "deepseek")` — asserts BOTH throw `KeychainError.isAccessDenied` and **DO NOT overwrite** `consolidatedVaultV1`!
   - Sets `keychain.simulateAccessDenied = false` and verifies `"sk-deepseek-1"` and `"AIza-gemini-2"` are 100% intact.
5. `aiProviderDiagnosticsClassifiesKeychainDeniedClearlyInPlainChinese`:
   - Passes `KeychainError.unexpectedStatus(errSecAuthFailed)` and `KeychainError.unexpectedStatus(errSecUserCanceled)` into `AIProviderDiagnostics.diagnose(_:configuration:presetID:)`.
   - Asserts `title` contains `"钥匙串"` and `"未授权"`, `summary` contains `"未丢失"`, and `suggestions` mention `"始终允许"`.
6. `localCodeSigningServiceDetectsIdentityPriorityAndResignContract`:
   - Verifies `LocalCodeSigningService.parsePreferredIdentity(fromFindIdentityOutput:)` prefers `"Developer ID Application: ..."` over `"Apple Development: ..."` over `"MurMur Reader Local Signer"`, and returns `nil` when `0 valid identities found`.
   - Uses `StubCommandRunner` to verify `enablePersistentSigning(repoRoot:appBundleURL:)` invokes `/bin/bash` with `["Scripts/setup-local-codesign.sh", "--resign-app", appBundleURL.path]` in `repoRoot` and returns `.readyToRelaunch(appBundleURL:)`.

---

## 4. Two-Batch Execution Plan + Headless Visual Aesthetic Gate (Helium High)

Execute in **2 clean TDD batches** (do NOT skip tests or weaken assertions; stop immediately and report if any compile/test failure repeats twice):

### Batch 1 — Core Keychain Vault, Non-Destructive Diagnostics, Local Code-Signing Service/Scripts & All TDD Checks
1. Write all 6 new TDD checks in `Sources/NativeSpeakerCoreChecks/main.swift` first.
2. Implement Core & Scripts:
   - `Sources/NativeSpeakerCore/KeychainStore.swift`
   - New `Sources/NativeSpeakerCore/APIKeyVaultStore.swift`
   - `Sources/NativeSpeakerCore/ProviderAPIKeyStore.swift`
   - `Sources/NativeSpeakerCore/SpeechAPIKeyStore.swift`
   - `Sources/NativeSpeakerCore/AIProviderDiagnostic.swift`
   - `Sources/NativeSpeakerCore/AppUpdater.swift` (`LocalCodeSigningStatus` & `LocalCodeSigningService`)
   - `Sources/NativeSpeakerAIValidation/main.swift`
   - New `Scripts/setup-local-codesign.sh` (`chmod +x`) & updated `Scripts/package-macos-app.sh` (`0.48.0` build `48`)
3. Run:
   ```sh
   swift build
   swift run NativeSpeakerCoreChecks
   swift run NativeSpeakerExplainQualityChecks
   swift run NativeSpeakerSmokeTests
   bash -n Scripts/setup-local-codesign.sh Scripts/package-macos-app.sh Scripts/update-local.sh
   ```
   Confirm 100% green before starting Batch 2.

### Batch 2 — App ViewModel & Recovery UI, `Settings > General` 1-Click Signer, Headless Visual Aesthetic Gate, Docs, Packaging & Git Closure
1. Update `Sources/NativeSpeakerApp/AIServiceStatus.swift`, `Sources/NativeSpeakerApp/ReaderViewModel.swift`, `Sources/NativeSpeakerApp/SettingsComponents.swift`, `Sources/NativeSpeakerApp/ExplanationPanel.swift`, `Sources/NativeSpeakerApp/SettingsModelsTab.swift`, `Sources/NativeSpeakerApp/SettingsVoiceTab.swift`, `Sources/NativeSpeakerApp/SettingsGeneralTab.swift`, and `Sources/NativeSpeakerApp/UpdateSheet.swift`.
2. **Mandatory Headless Visual Aesthetic Gate**:
   - Render offscreen PNG snapshots using isolated temp `FileStore` + `InMemoryKeychainStore` + isolated `UserDefaults` (**ZERO real Keychain prompts, ZERO live network calls, ZERO production Application Support writes!**) to `/tmp/nsr-r91-*.png` across **Light & Dark appearances**:
     1. **`1320×840` & `720×760` — Workspace with `isKeychainAccessDenied = true` and active text selection** (Light & Dark): verify `FloatingSelectionPill` still displays `Explain ⌘↩` (NOT `Setup AI`), `ExplanationPanel` top shows calm amber `KeychainLockedBanner` (`重新授权并精讲`), zero clipping or crowding even at `720pt` half-screen width.
     2. **`720×640` — `Settings > Models` with `isKeychainAccessDenied = true`** (Light & Dark): verify configured presets in the left sidebar still show `key.fill` icons, active header shows amber `Keychain Locked` pill (NOT `Needs Key`), and `KeychainLockedBanner` (`重新授权解锁`) sits cleanly above the API Key card.
     3. **`720×640` — `Settings > General > Updates` in `adhoc` state vs `localPersistentSigner` state** (Light & Dark): verify **`开启升级免密保护`** callout & button look balanced, native, and unclipped in `adhoc` mode, and switch to a clean green **`已开启（本机固定签名，更新版本免钥匙串弹窗）`** readout when enabled.
   - Inspect EVERY rendered PNG with `read_file` against the Frontend Craft Guardrails, fix any alignment/contrast/wrapping issue before packaging, then remove `/tmp/nsr-r91-*.png`.
3. Update `STATE.md` (including R92 & R93 roadmap items in `Next Candidate Tasks`), `Docs/maintenance-log.md`, `README.md`, `Docs/manual-app-smoke-test.md`, `Docs/technical-tester-quickstart.md`, `Docs/friend-beta-test-guide.md`, and `Docs/friend-beta-handoff-message.md` (verify ZERO hardcoded user home directory paths in tracked docs!).
4. Run full verification, commit, tag `r91-keychain-vault-local-signer`, push, and rebuild desktop `.app`:

```sh
swift build
swift run NativeSpeakerCoreChecks
swift run NativeSpeakerExplainQualityChecks
swift run NativeSpeakerSmokeTests
Scripts/verify-round.sh --no-ai-validation
bash -n Scripts/setup-local-codesign.sh Scripts/package-macos-app.sh Scripts/update-local.sh
git diff --check
```

After committing & tagging `r91-keychain-vault-local-signer` and pushing `main` + tags, rebuild and verify the desktop bundle so its timestamp is strictly newer than the latest commit:

```sh
NSR_CREATE_DESKTOP_ALIAS=1 Scripts/package-macos-app.sh
xattr -cr "dist/MurMur Reader.app" 2>/dev/null || true
codesign --verify --deep --strict "dist/MurMur Reader.app"
/usr/libexec/PlistBuddy -c "Print :CFBundleShortVersionString" -c "Print :CFBundleVersion" -c "Print :NSRCodeSigningMode" "dist/MurMur Reader.app/Contents/Info.plist"
stat -f "%Sm %N" "dist/MurMur Reader.app"
git log -1 --format="%ci %h %s"
```

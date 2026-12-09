# R83 Sidebar Book-Grouped Favorites, PDF Page Context & Dual-Mode App Updater — Zero-Ambiguity Implementation Blueprint

- **Round**: R83 (`r83-sidebar-pdf-updater`)
- **App Version Target**: `0.41.0` build `41` (updated in `Scripts/package-macos-app.sh`)
- **Goal**:
  1. Redesign the left sidebar into a calm single-tree book-grouped structure with collapsible per-book Favorites, count badges, `Collapse All`, persisted expansion state, and an on-demand `Removed Sources` section for orphaned favorites.
  2. Scope PDF selection context extraction to the selected page(s) (+ adjacent page edges) in `PDFKitReadingView` and `PDFSelectionPayloadBuilder` so common phrases never pull context from earlier pages, while preserving full-document fallback.
  3. Add a zero-dependency dual-mode App Updater inspired by the local-Git self-updater architecture:
     - **Local Git mode** (auto-detected when launched from `<repo>/dist/MurMur Reader.app`): silent 24h startup check (optional toggle) + manual check via `git fetch origin main`, dirty-tree safety guard, build-before-package safety, one-click `Update & Relaunch` with detached restarter, plus a standalone `Scripts/update-local.sh` CLI helper.
     - **Standalone / Zip mode** (no `.git` repo): public read-only GitHub Releases API check with semantic version comparison and `Open GitHub Releases` button.
- **Out of Scope (Do NOT implement in R83)**:
  - Dedicated Bookshelf view (deferred to R84 via `/plan`).
  - Sparkle, Apple Developer ID signing, notarization, or third-party SwiftPM dependencies.
  - Streaming SSE responses or splitting `Library.json`.
  - PDF page-internal bounding-box highlighting or screenshot OCR coordinate anchors.
  - Renaming internal package/product names, `BUNDLE_ID`, `KeychainStore.service` (`"NativeSpeakerReader"`), or `Application Support` directory.

---

## 1. Exact File Change List

### New Files
1. `Sources/NativeSpeakerCore/AppUpdater.swift` — `SemanticVersion`, `AppUpdateInstallationMode`, `AppUpdateEnvironment`, `AppUpdateCheckResult`, `AppUpdateApplyResult`, `AppUpdateError`, `CommandRunning`, `ProcessCommandRunner`, `LocalGitUpdater`, `GitHubReleaseUpdater`, `UpdatePreferencesStore`, and `AppUpdateService`.
2. `Sources/NativeSpeakerApp/UpdateSheet.swift` — Calm macOS sheet for checking updates, viewing commit/release summaries, running `Update & Relaunch` (with inline progress & inline error), copying the local update command, or opening GitHub Releases.
3. `Scripts/update-local.sh` — Executable bash CLI helper mirroring the local-Git update + build + package + relaunch flow.

### Modified Code Files
4. `Sources/NativeSpeakerCore/ReadingStateStore.swift` — Persist/load expanded sidebar document IDs (`Set<UUID>`) and `Removed Sources` expansion state (`Bool`).
5. `Sources/NativeSpeakerCore/PDFSelectionPayloadBuilder.swift` — Add `payload(rawSelection:localContextText:documentText:contextRadius:)` overload while keeping existing signature intact.
6. `Sources/NativeSpeakerApp/PDFKitReadingView.swift` — Pass `PDFSelectionSnapshot` (`rawSelection`, `pageIndex`, `pageContextWindow` built from selected page(s) + prev-page tail / next-page head) out of `onSelectionChange`.
7. `Sources/NativeSpeakerApp/ReaderPane.swift` — Consume `PDFSelectionSnapshot` and pass `localContextText` into `PDFSelectionPayloadBuilder` and exact `pageIndex` into `SourceAnchor.pdfPage`.
8. `Sources/NativeSpeakerApp/LibrarySidebar.swift` — Replace the two flat sections with the single unified book tree + collapsible per-book Favorites + `★ N` badge + `Collapse All` + conditional collapsible `Removed Sources` section + safe value-bound delete confirmation.
9. `Sources/NativeSpeakerApp/ReaderViewModel.swift` — Add sidebar expansion state persistence methods + updater state (`availableUpdate`, `isCheckingForUpdates`, `isApplyingUpdate`, `updateProgressMessage`, `updateErrorMessage`, `automaticallyChecksForUpdates`, `checkForUpdates(userInitiated:)`, `applyLocalUpdateAndRelaunch()`, `localUpdateCommandString()`).
10. `Sources/NativeSpeakerApp/NativeSpeakerReaderApp.swift` — Add `CommandGroup(after: .appInfo)` with `"Check for Updates..."` menu command posting `.checkForUpdatesShortcut`.
11. `Sources/NativeSpeakerApp/ContentView.swift` — Listen for `.checkForUpdatesShortcut`, show an unobtrusive toolbar `Update` pill ONLY when an update is available, present `UpdateSheet`, and trigger silent automatic check once on launch (non-demo only).
12. `Sources/NativeSpeakerApp/SettingsSheet.swift` — Add `Section("Updates")` (current version, install mode, auto-check toggle, status, `"Check for Updates"` button) and add optional public update-check note in `Section("Privacy")`.
13. `Scripts/package-macos-app.sh` — Bump `VERSION="0.41.0"` and `BUILD_NUMBER="${NSR_BUILD_NUMBER:-41}"`.
14. `Sources/NativeSpeakerCoreChecks/main.swift` — Add TDD unit tests for ALL new Core contracts (zero real network/git/Keychain calls).

### Modified Documentation Files (Lightweight Cadence)
15. `STATE.md` — Update current snapshot to R83 (`0.41.0` build `41`, tag `r83-sidebar-pdf-updater`) and update next steps.
16. `Docs/maintenance-log.md` — Prepend concise R83 log entry.
17. `Docs/manual-app-smoke-test.md` — Add R83 manual checks (book-grouped collapsible sidebar, PDF page-scoped context, local-Git / release update check).
18. `README.md` — Briefly document book-grouped collapsible Favorites and built-in update checking / `Scripts/update-local.sh`, and update version `0.41.0` build `41`.

---

## 2. Interface Contracts & Core Behavior

### Pillar 1: Left Sidebar Book-Grouped Collapsible Favorites

#### `Sources/NativeSpeakerCore/ReadingStateStore.swift`
- Add persistence helpers (using existing `defaults: UserDefaults`):
  - `public func loadExpandedSidebarDocumentIDs() -> Set<UUID>`
  - `public func saveExpandedSidebarDocumentIDs(_ ids: Set<UUID>)`
  - `public func loadRemovedSourcesExpanded() -> Bool` (defaults to `false`)
  - `public func saveRemovedSourcesExpanded(_ isExpanded: Bool)`
- Storage keys:
  - `"NativeSpeakerReader.expandedSidebarDocumentIDs"` (JSON-encoded `[String]`)
  - `"NativeSpeakerReader.removedSourcesExpanded"` (`Bool`)

#### `Sources/NativeSpeakerApp/ReaderViewModel.swift`
- Add `@Published private(set) var expandedSidebarDocumentIDs: Set<UUID>` (loaded from `readingStateStore` in `init`; default empty = all books collapsed).
- Add `@Published private(set) var isRemovedSourcesExpanded: Bool` (loaded from `readingStateStore` in `init`; default `false`).
- Methods:
  - `func isFavoritesExpanded(for documentID: UUID) -> Bool`
  - `func toggleFavoritesExpanded(for documentID: UUID)` (toggles membership in `expandedSidebarDocumentIDs` and persists via `readingStateStore`)
  - `func toggleRemovedSourcesExpanded()` (toggles `isRemovedSourcesExpanded` and persists)
  - `func collapseAllSidebarFavorites()` (clears `expandedSidebarDocumentIDs`, sets `isRemovedSourcesExpanded = false`, persists both)
  - `var hasAnyExpandedSidebarFavorites: Bool` (`!expandedSidebarDocumentIDs.isEmpty || isRemovedSourcesExpanded`)
  - In `deleteDocument(_:)`: also remove `document.id` from `expandedSidebarDocumentIDs` and persist if present.
- Note: Starring a new favorite (`toggleFavorite`) MUST NOT auto-expand its book; it quietly increments the book's `★ N` badge.

#### `Sources/NativeSpeakerApp/LibrarySidebar.swift`
- **Unified Single-Tree Structure**:
  1. **`Section` ("Library")**:
     - Header: `HStack` with `Text("Library")`, `Spacer()`, and when `viewModel.hasAnyExpandedSidebarFavorites` is `true`, a subtle `"Collapse All"` plain button (`font(.caption2)`, `.foregroundStyle(.secondary)`).
     - When `viewModel.repository.documents.isEmpty`: keep `EmptySidebarRow`.
     - Otherwise, `ForEach(viewModel.repository.documents) { document in ... }`:
       - Compute `docFavorites = viewModel.repository.history.filter { $0.isFavorite && $0.documentID == document.id }`.
       - Render `DocumentRow` as an `HStack(spacing: 6)` with TWO separate non-overlapping interactive targets (do NOT put `.onTapGesture` on the outer row):
         - **Main book target** (`Button { viewModel.selectedDocument = document }` with `.buttonStyle(.plain)`, `.frame(maxWidth: .infinity, alignment: .leading)`, `.contentShape(Rectangle())`): document icon, title, kind + cached word count.
         - **Favorites disclosure pill** (ONLY shown when `!docFavorites.isEmpty`): `Button { viewModel.toggleFavoritesExpanded(for: document.id) }` showing `star.fill` (yellow/amber), `docFavorites.count`, and `chevron.down` / `chevron.right` (`.buttonStyle(.plain)`, compact capsule background, `.help(...)`). Tapping this pill MUST NOT switch `viewModel.selectedDocument`.
       - Keep `.listRowBackground(viewModel.selectedDocument?.id == document.id ? Color.accentColor.opacity(0.12) : Color.clear)`.
       - Attach `.contextMenu` with destructive `"Delete Document"` AND `.swipeActions(edge: .trailing, allowsFullSwipe: false)` with destructive `"Delete"` — BOTH set `pendingDocumentDeletion = document` directly by value (REMOVE the old index-based `.onDelete` modifier so expanded child rows can never cause index mismatch!).
       - Immediately after the `DocumentRow`, if `!docFavorites.isEmpty && viewModel.isFavoritesExpanded(for: document.id)`:
         - Render `ForEach(docFavorites) { item in FavoriteSidebarRow(...) .padding(.leading, 18) }`.
         - Inside each book's child `FavoriteSidebarRow`, show the selected text, date (or `"Viewing in Explain"` when active), and `.contextMenu` with `"Remove Favorite"` (`viewModel.toggleFavorite(item)`).
  2. **Conditional `Section` ("Removed Sources")**:
     - Compute `orphanedFavorites = viewModel.repository.history.filter { $0.isFavorite && ($0.documentID == nil || viewModel.sourceDocument(for: $0) == nil) }`.
     - **ONLY render this section when `!orphanedFavorites.isEmpty`**.
     - Section header (or collapsible header row) shows `"Removed Sources"`, count pill `★ \(orphanedFavorites.count)`, and expand/collapse chevron calling `viewModel.toggleRemovedSourcesExpanded()`.
     - When `viewModel.isRemovedSourcesExpanded`, list `orphanedFavorites` using `FavoriteSidebarRow` (preserving orange `source missing` hint and `"Viewing in Explain"` state, plus `.contextMenu` `"Remove Favorite"`).

---

### Pillar 2: PDF Page-Scoped Context Extraction

#### `Sources/NativeSpeakerCore/PDFSelectionPayloadBuilder.swift`
- Keep `public func payload(rawSelection: String, documentText: String, contextRadius: Int = 700) -> PDFSelectionPayload` unchanged for full backward compatibility.
- Add:
  ```swift
  public func payload(
      rawSelection: String,
      localContextText: String?,
      documentText: String,
      contextRadius: Int = 700
  ) -> PDFSelectionPayload
  ```
- Behavior:
  1. If `rawSelection.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty`, return empty `PDFSelectionPayload`.
  2. `let cleanedSelection = cleaner.clean(rawSelection)`.
  3. If `let local = localContextText`, `!local.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty`, and `let localSnippet = local.matchedContextSnippet(around: rawSelection, radius: contextRadius)` (returns `nil` when `rawSelection` is not found in `local`, instead of blindly returning `prefix`):
     - Use `localSnippet` as `rawContext`.
  4. Otherwise fall back to `documentText.contextSnippet(around: rawSelection, radius: contextRadius)` (existing behavior).
  5. Return `PDFSelectionPayload(selectedText: cleanedSelection, surroundingContext: cleaner.clean(rawContext))`.

#### `Sources/NativeSpeakerApp/PDFKitReadingView.swift` & `ReaderPane.swift`
- Define:
  ```swift
  struct PDFSelectionSnapshot: Equatable {
      var rawSelection: String
      var pageIndex: Int?
      var pageContextWindow: String?
  }
  ```
- Update `PDFKitReadingView.onSelectionChange` (both `#if os(macOS)` and `#elseif os(iOS)`) from `(String) -> Void` to `(PDFSelectionSnapshot) -> Void`.
- In `PDFKitReadingView.Coordinator.selectionChanged(_:)`:
  - When `pdfView.currentSelection == nil`: emit `PDFSelectionSnapshot(rawSelection: "", pageIndex: nil, pageContextWindow: nil)`.
  - When `selection.pages.count > 2`: call `onOversizedSelection(...)` as before.
  - Otherwise:
    - Determine sorted unique page indices of `selection.pages` inside `pdfView.document`.
    - `primaryPageIndex = sortedIndices.first ?? currentPageIndex`.
    - Build `pageContextWindow` helper:
      - If `minIndex > 0`, take the last `900` characters of `document.page(at: minIndex - 1)?.string` (trimmed).
      - Include full `document.page(at: idx)?.string` for each `idx` in `minIndex...maxIndex`.
      - If `maxIndex + 1 < document.pageCount`, take the first `900` characters of `document.page(at: maxIndex + 1)?.string` (trimmed).
      - Join non-empty segments with `"\n\n"`.
    - Emit `PDFSelectionSnapshot(rawSelection: selection.string ?? "", pageIndex: primaryPageIndex, pageContextWindow: pageContextWindow)`.
- In `ReaderPane.swift`:
  - Guard `SelectionSizeGuard` on `snapshot.rawSelection`.
  - Call `PDFSelectionPayloadBuilder().payload(rawSelection: snapshot.rawSelection, localContextText: snapshot.pageContextWindow, documentText: document.textContent)`.
  - Compute `let pageIndex = snapshot.pageIndex ?? viewModel.pdfPageIndex(for: document)` for `SourceAnchor.pdfPage(pageIndex, selectedText: payload.selectedText)`.

---

### Pillar 3: Dual-Mode App Updater (Local Git One-Click Update & Relaunch + GitHub Releases Fallback)

#### `Sources/NativeSpeakerCore/AppUpdater.swift`
- Note: `ExistentialAny` is enabled — always write `any CommandRunning`.
- Constants:
  - `public static let defaultGitHubOwner = "potatodoooog-debug"`
  - `public static let defaultGitHubRepo = "native-speaker-reader"`
  - `public static let defaultReleasesPageURL = URL(string: "https://github.com/potatodoooog-debug/native-speaker-reader/releases")!`
  - `public static let defaultLatestReleaseAPIURL = URL(string: "https://api.github.com/repos/potatodoooog-debug/native-speaker-reader/releases/latest")!`

1. **`SemanticVersion: Comparable, Equatable, Codable, Sendable`**:
   - `public init?(_ raw: String)`: strips whitespace and optional leading `"v"` / `"V"`, ignores optional `-prerelease` / `+build` suffix for core numeric tuple, parses `major.minor.patch` (allowing `major.minor` as `.0`), preserves optional `prerelease: String?` so `"0.41.0-beta.1" < "0.41.0"`.
   - Implements `<` comparing `(major, minor, patch)`, then final release (`prerelease == nil`) > prerelease (`prerelease != nil`).

2. **`AppUpdateInstallationMode: Equatable, Sendable`**:
   - `case localGitRepository(repoRoot: URL, appBundleURL: URL)`
   - `case standaloneRelease`
   - `AppUpdateEnvironment.detect(bundleURL: URL, fileManager: FileManager = .default) -> AppUpdateInstallationMode`:
     - `let resolved = bundleURL.resolvingSymlinksInPath()`
     - If `resolved.pathExtension == "app"`, parent directory name is `"dist"`, let `repoRoot = resolved.deletingLastPathComponent().deletingLastPathComponent()`:
       - Check `fileManager.fileExists(atPath: repoRoot.appending(path: ".git").path)` AND `fileManager.fileExists(atPath: repoRoot.appending(path: "Scripts/package-macos-app.sh").path)`.
       - If both exist -> return `.localGitRepository(repoRoot: repoRoot, appBundleURL: resolved)`.
     - Otherwise -> return `.standaloneRelease`.

3. **`CommandRunning` & `ProcessCommandRunner`**:
   - `ProcessCommandRunner` runs `Foundation.Process` asynchronously off the MainActor:
     - Merges `environment` over `ProcessInfo.processInfo.environment` and guarantees `PATH` contains `/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin` (CRITICAL for Finder-launched GUI `.app`!).
     - Always forces `GIT_TERMINAL_PROMPT=0` and `GCM_INTERACTIVE=never` for git invocations.
     - **Deadlock-safe pipe reading**: reads stdout and stderr asynchronously on concurrent `DispatchQueue.global(qos: .utility)` closures (or `readabilityHandler`) BEFORE `waitUntilExit()`, so >64KB `swift build` output NEVER deadlocks!
     - Enforces `timeoutSeconds` via a cancellable timer that calls `process.terminate()` and returns a clean timeout error.
   - `resolveExecutable(named: String, extraCandidates: [String]) -> String?`: checks `/opt/homebrew/bin/<name>`, `/usr/local/bin/<name>`, `/usr/bin/<name>`, and `PATH` directories.

4. **`LocalGitUpdater: Sendable`**:
   - `public init(runner: any CommandRunning = ProcessCommandRunner(), gitExecutablePath: String? = nil, swiftExecutablePath: String? = nil)`
   - `checkForUpdate(repoRoot: URL, appBundleURL: URL, currentVersion: String) async throws -> AppUpdateCheckResult`:
     1. Resolve `git`; if missing, throw `AppUpdateError.gitNotFound`.
     2. Run `git -C <repoRoot> status --porcelain --untracked-files=no` -> `isWorkingTreeDirty = !stdout.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty`.
     3. Run `git -C <repoRoot> fetch origin main --quiet` (timeout 25s).
     4. Run `git -C <repoRoot> rev-list --left-right --count HEAD...origin/main` -> parse `aheadCount`, `behindCount`.
     5. If `behindCount > 0`:
        - Run `git -C <repoRoot> log --format=%s -n 5 HEAD..origin/main` -> `changeSummaries`.
        - Best-effort `git -C <repoRoot> show origin/main:Scripts/package-macos-app.sh` -> extract `VERSION="(.+?)"` via regex -> `latestVersion` (fallback `currentVersion`).
     6. Return `AppUpdateCheckResult(mode: .localGitRepository(repoRoot: repoRoot, appBundleURL: appBundleURL), currentVersion: currentVersion, latestVersion: latestVersion, hasUpdate: behindCount > 0, behindCommitCount: behindCount, isWorkingTreeDirty: isWorkingTreeDirty, changeSummaries: changeSummaries, releasePageURL: AppUpdateConstants.defaultReleasesPageURL, checkedAt: Date())`.
   - `applyUpdate(repoRoot: URL, appBundleURL: URL, refreshDesktopAlias: Bool, onProgress: @Sendable (String) -> Void) async throws -> AppUpdateApplyResult`:
     1. Resolve `git` and `swift`.
     2. Check `git status --porcelain --untracked-files=no`. If non-empty -> throw `AppUpdateError.dirtyWorkingTree`.
     3. `onProgress("Fetching latest updates...")` -> `git fetch origin main --quiet`.
     4. Compare `git rev-parse HEAD` vs `git rev-parse origin/main`; if equal -> return `.alreadyUpToDate`.
     5. `onProgress("Pulling latest code...")` -> `git pull --ff-only origin main` (timeout 45s).
     6. `onProgress("Building new version...")` -> `swift build -c release --product NativeSpeakerApp` in `repoRoot` (timeout 180s). **MUST succeed BEFORE touching `dist/MurMur Reader.app`!**
     7. `onProgress("Packaging MurMur Reader.app...")` -> `/bin/bash Scripts/package-macos-app.sh` in `repoRoot` (timeout 90s) with `NSR_CREATE_DESKTOP_ALIAS` set to `"1"` if `refreshDesktopAlias` is true.
     8. Return `.readyToRelaunch(appBundleURL: appBundleURL)`.
   - Also expose pure static helper `public static func localUpdateCommand(repoRoot: URL) -> String`:
     - Returns `cd '<shell-escaped repoRoot>' && Scripts/update-local.sh`.

5. **`GitHubReleaseUpdater: Sendable`**:
   - `public init(session: URLSession = .shared, apiURL: URL = AppUpdateConstants.defaultLatestReleaseAPIURL, releasesPageURL: URL = AppUpdateConstants.defaultReleasesPageURL)`
   - Sends public `GET` with `Accept: application/vnd.github+json`, `User-Agent: MurMurReader/<currentVersion>`, timeout `15s`.
   - If HTTP `404`: returns `AppUpdateCheckResult(mode: .standaloneRelease, currentVersion: currentVersion, latestVersion: nil, hasUpdate: false, behindCommitCount: 0, isWorkingTreeDirty: false, changeSummaries: [], releasePageURL: releasesPageURL, checkedAt: Date())` (NOT an error!).
   - Otherwise on 200: decodes `tag_name`, `name`, `body`, `html_url`; computes `hasUpdate` using `SemanticVersion(remoteTag) > SemanticVersion(currentVersion)`; extracts up to 5 concise non-empty bullet/summary lines from `body`.

6. **`UpdatePreferencesStore: Sendable`**:
   - Injectable `UserDefaults` (note: wrap or store suiteName/reference cleanly for Swift 6 `Sendable` compatibility, matching `ReadingStateStore`!).
   - Keys:
     - `"NativeSpeakerReader.automaticallyChecksForUpdates"` (defaults to `true` when unset!)
     - `"NativeSpeakerReader.lastAutomaticUpdateCheckAt"` (`Double` timestamp)
   - `shouldRunAutomaticCheck(now: Date = Date(), cooldownSeconds: TimeInterval = 86_400) -> Bool`: returns `false` if `!automaticallyChecksForUpdates`, `true` if never checked or `now.timeIntervalSince(lastDate) >= cooldownSeconds`.

7. **Detached Self-Restarter (`DetachedAppRelauncher` in `NativeSpeakerApp`)**:
   - Guard `#if os(macOS)`.
   - Launches `/bin/sh` with arguments:
     `["-c", "old_pid=\"$1\"; app_path=\"$2\"; i=0; while [ \"$i\" -lt 50 ]; do if ! kill -0 \"$old_pid\" 2>/dev/null; then break; fi; sleep 0.1; i=$((i + 1)); done; open \"$app_path\"", "_", "\(ProcessInfo.processInfo.processIdentifier)", appBundleURL.path]`
   - Sets `standardInput/Output/Error = FileHandle.nullDevice`, runs `try process.run()`, then calls `NSApplication.shared.terminate(nil)`.
   - **Never** interpolates file paths into the shell script string!

8. **`Scripts/update-local.sh`** (`chmod +x`):
   - `set -euo pipefail`, resolves `ROOT_DIR` relative to script location (zero hardcoded paths).
   - Verifies `.git` exists and `git status --porcelain --untracked-files=no` is empty (exits with clear message if dirty).
   - Runs `git fetch origin main --quiet` and `git pull --ff-only origin main`.
   - Runs `swift build -c release --product NativeSpeakerApp` first.
   - Refreshes `NSR_CREATE_DESKTOP_ALIAS=1` if `~/Desktop/MurMur Reader` exists (or always when `NSR_CREATE_DESKTOP_ALIAS=1` is passed), calls `Scripts/package-macos-app.sh`.
   - Cleanly terminates any running `MurMur Reader` pointing at `dist/MurMur Reader.app/Contents/MacOS/NativeSpeakerApp` (using exact executable path match, never broad `killall`) and runs `open "dist/MurMur Reader.app"`.

9. **App UI (`NativeSpeakerReaderApp.swift`, `ContentView.swift`, `SettingsSheet.swift`, `UpdateSheet.swift`, `ReaderViewModel.swift`)**:
   - **Version helper**: reads `Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "0.41.0"` and `CFBundleVersion` (`"41"`).
   - **Silent auto-check**: triggered once in `ContentView.task` ONLY when `!viewModel.isDemoMode && viewModel.updatePreferencesStore.shouldRunAutomaticCheck()`. Errors during silent checks are swallowed cleanly without alerts; only `hasUpdate == true` sets `availableUpdate` and reveals the calm toolbar `Update` pill!
   - **Manual check**: via macOS menu `MurMur Reader > Check for Updates...` or Settings `Check for Updates` button -> opens `UpdateSheet` and runs `checkForUpdates(userInitiated: true)`.
   - **`UpdateSheet.swift`**:
     - Displays current version, installation mode (`Local Git build` vs `Standalone app`), and status:
       - Checking spinner
       - Up to date confirmation (`You're up to date`)
       - Update available card: latest version / `N new commits on main`, up to 5 summary bullets
       - Inline error banner inside `UpdateSheet` (NEVER hidden behind parent window!)
       - In **Local Git mode**:
         - If `isWorkingTreeDirty`: calm orange note explaining uncommitted edits block automatic pull, with `"Copy Update Command"` button.
         - If clean & update available: primary prominent **`Update & Relaunch`** button (disabled while `isApplyingUpdate`; shows live step progress), secondary `"Copy Command"` button (copies `LocalGitUpdater.localUpdateCommand(repoRoot:)` to clipboard with feedback), and `"Open Releases"` link.
         - Quiet caption: `"After a local rebuild, macOS Keychain may occasionally ask once to allow access to saved API keys."`
       - In **Standalone mode**:
         - Primary **`Open GitHub Releases`** button (`NSWorkspace.shared.open`).
   - **Settings (`SettingsSheet.swift`)**:
     - Add `Section("Updates")` with Version, Mode (`Local Git build` / `Standalone app`), Toggle `"Automatically check for updates"`, status summary, and `"Check for Updates..."` button (triggers check and opens `UpdateSheet`).
     - In `Section("Privacy")`, add `LabeledContent("Update check", value: "Public GitHub only (optional)")`.

---

## 3. Mandatory TDD Test Cases (`Sources/NativeSpeakerCoreChecks/main.swift`)

Write these checks FIRST (using mocks — NEVER invoke real `git` on the live repo, NEVER hit live GitHub network, NEVER touch real macOS Keychain):

1. `readingStateStorePersistsSidebarExpansionState`:
   - Uses isolated temporary `UserDefaults` suite.
   - Verifies empty default `loadExpandedSidebarDocumentIDs()`, saving/reloading multiple UUIDs, and `Removed Sources` boolean default (`false`) + toggle persistence.
2. `pdfSelectionPayloadUsesLocalPageContextBeforeFullBook`:
   - Full book has `"I mean it."` on early page (context `"Early chapter intro"`) AND on late page (context `"Late harbor dialogue"`).
   - Passing `localContextText` from late page + `documentText` of full book verifies `surroundingContext` contains `"Late harbor dialogue"` and NOT `"Early chapter intro"`.
   - Also verifies fallback to `documentText` when `localContextText` does not match, and verifies `PDFSelectionTextCleaner` still repairs `"IT mean"` inside local page context.
3. `semanticVersionComparesReleaseAndPrereleaseVersions`:
   - Verifies `"0.41.0" > "0.40.0"`, `"v0.41.0" == "0.41.0"`, `"0.41.0-beta.1" < "0.41.0"`, `"1.0.0" > "0.99.9"`, and invalid strings return `nil`.
4. `appUpdateEnvironmentDetectsLocalGitAndStandaloneModes`:
   - Uses temporary directories: confirms `<tmp>/repo/dist/MurMur Reader.app` WITH `.git` and `Scripts/package-macos-app.sh` resolves to `.localGitRepository`, while `<tmp>/Applications/MurMur Reader.app` (without `.git`) resolves to `.standaloneRelease`.
5. `localGitUpdaterChecksBehindCountAndDirtyState`:
   - Uses `StubCommandRunner` returning clean/dirty status, `0\t3` rev-list counts, 3 commit subjects, and `VERSION="0.42.0"` from `git show`.
   - Verifies `hasUpdate == true`, `behindCommitCount == 3`, `latestVersion == "0.42.0"`, and `changeSummaries.count == 3`.
6. `localGitUpdaterBlocksApplyWhenWorkingTreeIsDirty`:
   - Uses `StubCommandRunner` returning modified file in `git status --porcelain`.
   - Verifies `applyUpdate` throws `AppUpdateError.dirtyWorkingTree` and NEVER executes `git pull`, `swift build`, or `package-macos-app.sh`.
7. `localGitUpdaterBuildsBeforePackagingAndAbortsOnBuildFailure`:
   - Case A (build fails): `swift build` returns exit code 1 -> `applyUpdate` throws AND `Scripts/package-macos-app.sh` is NEVER invoked.
   - Case B (build succeeds): verifies exact call order `status` -> `fetch` -> `rev-parse` -> `pull --ff-only` -> `swift build -c release` -> `package-macos-app.sh`, returning `.readyToRelaunch`.
8. `githubReleaseUpdaterParsesNewerReleaseAndTreats404AsUpToDate`:
   - Uses `StubURLProtocol` (same pattern as existing `AIClient` tests!).
   - Verifies HTTP 200 with `"tag_name": "v0.42.0"` returns `hasUpdate == true` with parsed summary lines and `html_url`; HTTP 200 with `"v0.41.0"` returns `hasUpdate == false`; HTTP 404 returns `hasUpdate == false` without throwing.
9. `updatePreferencesStoreEnforces24HourCooldown`:
   - Isolated `UserDefaults` suite: default `automaticallyChecksForUpdates == true`, first `shouldRunAutomaticCheck` is `true`, immediately after recording check is `false`, after `+86_401` seconds is `true`, and when toggled `false` is always `false`.

---

## 4. Verification, Packaging & Git Closure Checklist

Run all commands in order and record exact outputs in the final report:

```sh
swift build
swift run NativeSpeakerCoreChecks
swift run NativeSpeakerExplainQualityChecks
swift run NativeSpeakerSmokeTests
Scripts/verify-round.sh --no-ai-validation
bash -n Scripts/update-local.sh
git grep -n '/Users/' -- '*.md' 'Docs/*.html' ':!Docs/r82-trust-safety-blueprint.md' ':!Docs/r83-sidebar-pdf-updater-blueprint.md' || true
```

Commit all R83 changes (including `Docs/r83-sidebar-pdf-updater-blueprint.md`) to `main`, tag `r83-sidebar-pdf-updater`, push `git push origin main --tags`, **AND THEN** build the fresh desktop `.app` so the packaged `.app` timestamp is strictly newer than the latest commit:

```sh
NSR_CREATE_DESKTOP_ALIAS=1 Scripts/package-macos-app.sh
xattr -cr "dist/MurMur Reader.app" 2>/dev/null || true
codesign --verify --deep --strict "dist/MurMur Reader.app"
stat -f "%Sm %N" "dist/MurMur Reader.app"
git log -1 --format="%ci %h %s"
```

- Confirm `Scripts/update-local.sh` is executable (`chmod +x Scripts/update-local.sh`).
- Confirm `Info.plist` inside `dist/MurMur Reader.app` reports version `0.41.0` build `41`.
- If the same compile or test failure persists after 2 fix attempts, STOP immediately and report the exact root cause without loosening any assertion.

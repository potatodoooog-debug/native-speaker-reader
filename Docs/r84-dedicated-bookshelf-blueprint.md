# R84 Dedicated Bookshelf — Zero-Ambiguity Implementation Blueprint

- **Round**: R84 (`r84-dedicated-bookshelf`)
- **App Version Target**: `0.42.0` build `42` (updated in `Scripts/package-macos-app.sh`)
- **Goal**:
  1. Introduce a dedicated, Apple-native full-window **Bookshelf** (`BookshelfView`) toggled cleanly from the toolbar (`Bookshelf` / `Reader`) and `Cmd + 0`, while cold-starting directly into the last-read book (or Bookshelf when the library is empty) and preserving R83's collapsible per-book sidebar Favorites inside Reader.
  2. Render and cache real **PDF page-1 covers** and **top-aligned screenshot thumbnails** asynchronously off the main thread (`CoverThumbnailService` + `<Application Support>/NativeSpeakerReader/Thumbnails/`), with calm editorial paper covers for pasted/plain text documents.
  3. Provide practical V1 library management with **zero `Library.json` schema breaking changes**: format filter (`All` / `PDF` / `Screenshots` / `Text`), live search, 4 sort modes (`Recently Read` / `Recently Added` / `Most Favorited` / `Title`), Grid/List toggle, scene-aware drag-and-drop & multi-file import with inline progress, interactive `★ N` review jump linked to R83's sidebar, active `Reading` card highlight (no redundant top banner), inline-validated Rename, and confirmed Delete.
- **Out of Scope (Do NOT implement in R84)**:
  - Custom folders, tags/collections, or multi-select batch delete.
  - Splitting `Library.json`, streaming SSE explanations, Sparkle/notarization, or iOS UI redesign.
  - Refreshing `Docs/dashboard.html` screenshots (keep `dashboard.html` untouched in this round; refresh only after live visual review).
  - Adding any third-party SwiftPM dependencies or external design skills/CLI tools.
  - Renaming internal package/product names, `BUNDLE_ID`, `KeychainStore.service` (`"NativeSpeakerReader"`), or `Application Support` directory.

---

## 1. Exact File Change List

### New Files
1. `Sources/NativeSpeakerCore/BookshelfQuery.swift` — `BookshelfFilterKind`, `BookshelfSortOrder`, `BookshelfDisplayStyle`, `BookshelfDocumentSummary`, `BookshelfProgressFormatter`, and `BookshelfQuery.filterAndSort(...)`.
2. `Sources/NativeSpeakerApp/CoverThumbnailService.swift` — Swift-6-safe async PDF/image cover renderer + disk PNG cache + `@MainActor` `NSCache` memory cache.
3. `Sources/NativeSpeakerApp/BookshelfView.swift` — Full-window Dedicated Bookshelf UI (Grid & List modes, editorial text covers, drag-and-drop overlay, inline import progress pill, `RenameDocumentSheet`, delete confirmation dialog, empty states).

### Modified Code Files
4. `Sources/NativeSpeakerCore/FileStore.swift` — Add `thumbnailsDirectory()`, `thumbnailURL(for:)`, and `removeThumbnail(for:)`.
5. `Sources/NativeSpeakerCore/ReadingRepository.swift` — Add `ReadingRepositoryError.emptyDocumentTitle`, `renameDocument(_:title:) throws`, and thumbnail cleanup inside `deleteDocument(_:)`.
6. `Sources/NativeSpeakerCore/ReadingStateStore.swift` — Persist `lastOpenedDate`, `pdfPageCount`, `BookshelfDisplayStyle`, `BookshelfSortOrder`, and `removeDocumentState(for:)`.
7. `Sources/NativeSpeakerApp/PDFKitReadingView.swift` — Add optional `onPageCountResolved: (Int) -> Void = { _ in }` callback so opening a PDF caches its exact page count.
8. `Sources/NativeSpeakerApp/ReaderPane.swift` — Wire `onPageCountResolved` to `viewModel.updatePDFPageCount(_:for:)`.
9. `Sources/NativeSpeakerApp/ReaderViewModel.swift` — Add `AppSurface`, Bookshelf state/actions (`openBookshelf`, `openReader`, `toggleBookshelf`, `openDocumentFromBookshelf`, `openDocumentForFavoritesReview`, `renameDocument`, `importFiles`, `bookshelfSummaries`, `updatePDFPageCount`), `CoverThumbnailService` wiring, `importProgressText`, and cleanup in `deleteDocument(_:)`.
10. `Sources/NativeSpeakerApp/NativeSpeakerReaderApp.swift` — Add `"Toggle Bookshelf"` (`Cmd + 0`) menu command posting `.toggleBookshelfShortcut`.
11. `Sources/NativeSpeakerApp/ContentView.swift` — Switch between `BookshelfView` and reader `workspace`, add leading `Bookshelf` / `Reader` toolbar button, hide `Layout` & `Focus` menus while on Bookshelf, guard `Cmd + Return` when on Bookshelf, observe `shouldEnsureSidebarVisibleForReview`, and enable `allowsMultipleSelection: true` on `.fileImporter`.
12. `Scripts/package-macos-app.sh` — Bump `VERSION="0.42.0"` and `BUILD_NUMBER="${NSR_BUILD_NUMBER:-42}"`.
13. `Sources/NativeSpeakerCoreChecks/main.swift` — Add 6 deterministic TDD unit tests (temporary directories & isolated `UserDefaults` suites only; zero real Keychain/network/live-repo touches).

### Modified Documentation Files (Lightweight Cadence)
14. `STATE.md` — Update current snapshot to R84 (`0.42.0` build `42`, tag `r84-dedicated-bookshelf`) and next steps.
15. `Docs/maintenance-log.md` — Prepend concise R84 log entry.
16. `Docs/manual-app-smoke-test.md` — Add R84 Dedicated Bookshelf manual verification checklist.
17. `README.md` — Briefly mention Dedicated Bookshelf (`Cmd + 0`, covers, progress, drag-and-drop import, rename) and update version `0.42.0` build `42`.

---

## 2. Interface Contracts & Core Behavior

### Component 1: Core Storage, Rename & Bookshelf Query (`NativeSpeakerCore`)

#### `Sources/NativeSpeakerCore/FileStore.swift`
- Add:
  - `public func thumbnailsDirectory() throws -> URL` -> `<rootDirectory>/Thumbnails` (creates directory if needed).
  - `public func thumbnailURL(for documentID: UUID) throws -> URL` -> `<rootDirectory>/Thumbnails/\(documentID.uuidString).png`.
  - `public func removeThumbnail(for documentID: UUID)` -> best-effort `try? FileManager.default.removeItem(at: url)` if file exists.

#### `Sources/NativeSpeakerCore/ReadingRepository.swift`
- Add:
  ```swift
  public enum ReadingRepositoryError: Error, LocalizedError, Equatable, Sendable {
      case emptyDocumentTitle

      public var errorDescription: String? {
          switch self {
          case .emptyDocumentTitle:
              "Please enter a non-empty document title."
          }
      }
  }
  ```
- Extend `ReadingRepository` protocol & `LocalReadingRepository`:
  - `func renameDocument(_ document: ReadingDocument, title: String) throws`
    - Trim whitespace/newlines; if empty, throw `ReadingRepositoryError.emptyDocumentTitle`.
    - Locate matching document by `id`; update `title` and `updatedAt = Date()`, call `objectWillChange.send()`, and call `try saveToDisk()`.
- In `LocalReadingRepository.deleteDocument(_:)`: call `fileStore.removeThumbnail(for: document.id)` after `saveToDisk()`.

#### `Sources/NativeSpeakerCore/ReadingStateStore.swift`
- Add per-document Bookshelf metadata persistence (JSON dictionaries in `UserDefaults`, keeping `Library.json` untouched on navigation):
  - `public func loadLastOpenedDate(for documentID: UUID) -> Date?`
  - `public func saveLastOpenedDate(_ date: Date, for documentID: UUID)`
  - `public func loadPDFPageCount(for documentID: UUID) -> Int?`
  - `public func savePDFPageCount(_ pageCount: Int, for documentID: UUID)` (ignore `<= 0`)
  - `public func removeDocumentState(for documentID: UUID)` (removes entries for `documentID` from PDF page indexes, PDF page counts, text scroll fractions, and last-opened dates)
- Add Bookshelf UI preference persistence:
  - `public func loadBookshelfDisplayStyle() -> BookshelfDisplayStyle` (default `.grid`)
  - `public func saveBookshelfDisplayStyle(_ style: BookshelfDisplayStyle)`
  - `public func loadBookshelfSortOrder() -> BookshelfSortOrder` (default `.recentlyRead`)
  - `public func saveBookshelfSortOrder(_ order: BookshelfSortOrder)`
- Keys:
  - `"NativeSpeakerReader.lastOpenedTimestampsByDocumentID"` (`[String: Double]`)
  - `"NativeSpeakerReader.pdfPageCountsByDocumentID"` (`[String: Int]`)
  - `"NativeSpeakerReader.bookshelfDisplayStyle"` (`String`)
  - `"NativeSpeakerReader.bookshelfSortOrder"` (`String`)

#### `Sources/NativeSpeakerCore/BookshelfQuery.swift`
- All public types must be `Equatable`, `Sendable` (and `Codable` / `CaseIterable` / `Identifiable` where appropriate):
  ```swift
  public enum BookshelfFilterKind: String, CaseIterable, Identifiable, Codable, Sendable {
      case all
      case pdf
      case image
      case text

      public var id: String { rawValue }
      public var title: String {
          switch self {
          case .all: "All"
          case .pdf: "PDF"
          case .image: "Screenshots"
          case .text: "Text"
          }
      }
      public func matches(_ kind: DocumentKind) -> Bool { ... }
  }

  public enum BookshelfSortOrder: String, CaseIterable, Identifiable, Codable, Sendable {
      case recentlyRead
      case recentlyAdded
      case mostFavorited
      case title

      public var id: String { rawValue }
      public var title: String {
          switch self {
          case .recentlyRead: "Recently Read"
          case .recentlyAdded: "Recently Added"
          case .mostFavorited: "Most Favorited"
          case .title: "Title"
          }
      }
  }

  public enum BookshelfDisplayStyle: String, CaseIterable, Identifiable, Codable, Sendable {
      case grid
      case list

      public var id: String { rawValue }
      public var title: String {
          switch self {
          case .grid: "Grid"
          case .list: "List"
          }
      }
  }

  public struct BookshelfProgress: Equatable, Sendable {
      public var fraction: Double? // nil when unstarted/unknown; 0...1 when known
      public var label: String     // e.g. "Page 15 / 320", "42%", "Not started"
  }

  public enum BookshelfProgressFormatter {
      public static func format(
          kind: DocumentKind,
          pdfPageIndex: Int?,
          pdfPageCount: Int?,
          textScrollFraction: Double?
      ) -> BookshelfProgress
  }
  ```
  - **Exact `BookshelfProgressFormatter.format` rules**:
    - For `.pdf`:
      - If `let count = pdfPageCount, count > 0`:
        - `let pageNumber = min(max((pdfPageIndex ?? 0) + 1, 1), count)`
        - If `pdfPageIndex == nil || pdfPageIndex == 0`: `fraction = (count == 1 ? nil : 0)` or `nil` when unstarted — specifically: if `pdfPageIndex == nil`, return `fraction: nil, label: "\(count) \(count == 1 ? "page" : "pages")"`; if `let idx = pdfPageIndex, idx > 0` (or `idx == 0 && count > 0`): when `idx == 0`, return `fraction: nil, label: "Page 1 / \(count)"`; when `idx > 0`, return `fraction: Double(pageNumber) / Double(count), label: "Page \(pageNumber) / \(count)"`.
      - Else if `let idx = pdfPageIndex, idx > 0`: return `fraction: nil, label: "Page \(idx + 1)"`.
      - Else: return `fraction: nil, label: "Not started"`.
    - For `.text` and `.image`:
      - If `let raw = textScrollFraction`, clamped to `0...1`, and `clamped >= 0.01`:
        - `let pct = Int((clamped * 100).rounded())`
        - Return `fraction: clamped, label: "\(pct)%"`.
      - Else: return `fraction: nil, label: "Not started"`.
  - **`BookshelfDocumentSummary`**:
    - Fields: `id: UUID`, `title: String`, `kind: DocumentKind`, `wordCount: Int`, `createdAt: Date`, `lastOpenedAt: Date?`, `favoriteCount: Int`, `progress: BookshelfProgress`, `excerpt: String`.
    - Helper `BookshelfExcerpt.make(from text: String, maxLength: Int = 180) -> String`: collapses excess whitespace/blank lines into clean readable excerpt lines.
  - **`BookshelfQuery.filterAndSort(items:filter:searchText:sortOrder:) -> [BookshelfDocumentSummary]`**:
    1. Filter by `filter.matches(item.kind)`.
    2. Trim `searchText`; if non-empty, keep items whose `title` OR `excerpt` contains `trimmedQuery` using `.localizedCaseInsensitiveContains`.
    3. Sort deterministically:
       - `.recentlyRead`: `(a.lastOpenedAt ?? a.createdAt)` desc -> `createdAt` desc -> `title` ascending (`localizedCaseInsensitiveCompare`).
       - `.recentlyAdded`: `createdAt` desc -> `title` ascending.
       - `.mostFavorited`: `favoriteCount` desc -> `(lastOpenedAt ?? createdAt)` desc -> `title` ascending.
       - `.title`: `title` ascending (`localizedCaseInsensitiveCompare`) -> `createdAt` desc.

---

### Component 2: Swift-6-Safe Async Cover Thumbnail Service (`NativeSpeakerApp`)

#### `Sources/NativeSpeakerApp/CoverThumbnailService.swift`
- **Swift 6 Concurrency Safety Rule**: NEVER send `NSImage` across actor/Task boundaries! All off-main-actor rendering returns `Sendable` `CoverRenderPayload(pngData: Data?, pdfPageCount: Int?)`, and `NSImage(data:)` + `NSCache<NSString, NSImage>` live strictly on `@MainActor`!
- Structure:
  - `@MainActor final class CoverThumbnailService: ObservableObject` (or clean `@MainActor` cache with `func cachedImage(for documentID: UUID) -> NSImage?`, `func loadThumbnail(for document: ReadingDocument, sourceURL: URL?) async -> (image: NSImage?, pdfPageCount: Int?)`, `func invalidate(documentID: UUID)`).
  - Deduplicates in-flight `Task`s per `documentID` via `private var inFlightTasks: [UUID: Task<CoverRenderPayload, Never>]`.
  - Background worker (`Task.detached(priority: .utility)`):
    1. If `documentKind == .text`, return `CoverRenderPayload(pngData: nil, pdfPageCount: nil)` immediately.
    2. Check disk cache `fileStore.thumbnailURL(for: documentID)`: if PNG exists on disk, read `Data` (and for PDFs if `knownPageCount == nil`, optionally read `PDFDocument(url:)?.pageCount`).
    3. Otherwise render from `sourceURL`:
       - **PDF**: open `PDFDocument(url: sourceURL)`, capture `pageCount = pdf.pageCount`, render `page(at: 0)?.thumbnail(of: CGSize(width: 360, height: 480), for: .cropBox)`, encode PNG `Data` via `NSBitmapImageRep`, write atomically to disk cache URL, return `(pngData, pageCount)`.
       - **Image**: downsample using `ImageIO` (`CGImageSourceCreateWithURL` -> `CGImageSourceCreateThumbnailAtIndex` with `kCGImageSourceCreateThumbnailFromImageAlways: true`, `kCGImageSourceCreateThumbnailWithTransform: true`, `kCGImageSourceThumbnailMaxPixelSize: 480`), encode PNG `Data`, write atomically to disk cache URL, return `(pngData, nil)`.
  - Guard `#if os(macOS)` cleanly (with a minimal `#else` returning `(nil, nil)` so iOS compilation stays clean).

---

### Component 3: Surface Navigation, Scene-Aware Import & Review Synergy (`NativeSpeakerApp`)

#### `Sources/NativeSpeakerApp/ReaderViewModel.swift`
- Add `enum AppSurface: Equatable { case bookshelf, reader }` and `@Published var activeSurface: AppSurface`.
  - In `init`: `self.activeSurface = initialDocument == nil ? .bookshelf : .reader`.
- Add:
  - `let coverThumbnailService: CoverThumbnailService`
  - `@Published var bookshelfDisplayStyle: BookshelfDisplayStyle` (loaded in `init`, saved in `didSet`)
  - `@Published var bookshelfSortOrder: BookshelfSortOrder` (loaded in `init`, saved in `didSet`)
  - `@Published private(set) var importProgressText: String?`
  - `@Published private(set) var sidebarReviewRevealToken = UUID()` (or `shouldEnsureSidebarVisibleForReview: Bool` consumed by `ContentView` to exit `.explainFocus` when opening favorites from Bookshelf)
- Update `selectedDocument` `didSet`: when `let doc = selectedDocument`, call `readingStateStore.saveLastOpenedDate(Date(), for: doc.id)`.
- Navigation & Bookshelf methods:
  - `func openBookshelf()`: sets `activeSurface = .bookshelf`.
  - `func openReader()`: guards `selectedDocument != nil`, sets `activeSurface = .reader`.
  - `func toggleBookshelf()`: toggles between `.bookshelf` and `.reader` (only entering `.reader` if `selectedDocument != nil`).
  - `func openDocumentFromBookshelf(_ document: ReadingDocument)`: sets `selectedDocument = document`, saves `lastOpenedDate`, sets `activeSurface = .reader`.
  - `func openDocumentForFavoritesReview(_ document: ReadingDocument)`:
    - Sets `selectedDocument = document`, saves `lastOpenedDate`.
    - Inserts `document.id` into `expandedSidebarDocumentIDs` and persists via `readingStateStore.saveExpandedSidebarDocumentIDs(...)`.
    - Sets `activeSurface = .reader` and increments/triggers `shouldEnsureSidebarVisibleForReview = true`.
  - `func consumeEnsureSidebarVisibleForReview()`: sets `shouldEnsureSidebarVisibleForReview = false`.
  - `func renameDocument(_ document: ReadingDocument, title: String) -> String?`:
    - Calls `try repository.renameDocument(document, title: title)`.
    - On success: `objectWillChange.send()`, `showStatus("Renamed to \"\(document.title)\".", systemImage: "pencil")`, returns `nil`.
    - On error: returns `error.localizedDescription` for inline display inside `RenameDocumentSheet` (do NOT set `self.errorMessage` behind the sheet!).
  - `func updatePDFPageCount(_ pageCount: Int, for documentID: UUID)`:
    - Ignores `pageCount <= 0` or unchanged cached value; saves via `readingStateStore.savePDFPageCount(pageCount, for: documentID)` and triggers `objectWillChange.send()`.
  - `func bookshelfSummaries() -> [BookshelfDocumentSummary]`:
    - Pre-groups favorite counts in O(H) from `repository.history`.
    - Maps each `ReadingDocument` using cached `document.textMetrics.wordCount`, `readingStateStore.loadLastOpenedDate(for:)`, `BookshelfProgressFormatter.format(...)`, and `BookshelfExcerpt.make(from:)`.
  - `func importFiles(_ urls: [URL], openInReaderWhenFinished: Bool)`:
    - Filters empty list safely; runs async sequential import with `isImporting = true`, updating `importProgressText` (`urls.count > 1 ? "Importing \(index + 1) of \(urls.count)..." : "Importing \(url.lastPathComponent)..."`).
    - Reuses existing security-scoped access, duplicate detection, OCR/PDF extraction, and `repository.addImportedDocument`.
    - Tracks `importedCount`, `duplicateCount`, `failedMessages`, `lastImportedDocument`.
    - If `openInReaderWhenFinished` is `true` and `let target = lastImportedDocument`: sets `selectedDocument = target`, clears selection, sets `activeSurface = .reader`.
    - If `openInReaderWhenFinished` is `false` (drag-and-drop or multi-file pick): stays on current `activeSurface` (`.bookshelf`), sets `selectedDocument` only if `selectedDocument == nil`, and shows a clean summary toast (e.g. `"Imported 3 documents."`, `"Imported 2 documents · 1 already in Library."`).
    - Keep `func importFile(_ url: URL)` delegating to `importFiles([url], openInReaderWhenFinished: true)` for compatibility.
  - Update `addTextDocument(title:text:)` and `loadDemoArticle()` to also set `activeSurface = .reader`.
  - Update `deleteDocument(_:)`: also call `readingStateStore.removeDocumentState(for: document.id)` and `coverThumbnailService.invalidate(documentID: document.id)`. If `repository.documents.isEmpty`, set `activeSurface = .bookshelf`.

#### `Sources/NativeSpeakerApp/PDFKitReadingView.swift` & `ReaderPane.swift`
- Add `var onPageCountResolved: (Int) -> Void = { _ in }` to `PDFKitReadingView` (both macOS & iOS blocks, default empty closure).
- Call `onPageCountResolved(pdfDocument.pageCount)` when loading a new `PDFDocument` in `makeNSView` / `updateNSView` (and `makeUIView` / `updateUIView`).
- Wire `onPageCountResolved: { count in viewModel.updatePDFPageCount(count, for: document.id) }` in `ReaderPane.swift`.

#### `Sources/NativeSpeakerApp/NativeSpeakerReaderApp.swift` & `ContentView.swift`
- `NativeSpeakerReaderApp`: add `"Toggle Bookshelf"` with `.keyboardShortcut("0", modifiers: [.command])` posting `.toggleBookshelfShortcut`.
- `ContentView`:
  - Top-level body switches on `viewModel.activeSurface`:
    - `.bookshelf` -> `BookshelfView(viewModel: viewModel, onPasteText: ..., onImportFile: ...)`
    - `.reader` -> existing `workspace`
  - Add leading `ToolbarItem(placement: .navigation)` button:
    - When `.reader`: `Bookshelf` (`books.vertical`, hint `.bookshelf`).
    - When `.bookshelf`: `Reader` (`book.pages`, disabled if `viewModel.selectedDocument == nil`, hint `.reader`).
  - Only show `layoutMenu` and `focusMenu` when `viewModel.activeSurface == .reader`.
  - `.fileImporter`: set `allowsMultipleSelection: true`; on `.success(let urls)`, call `viewModel.importFiles(urls, openInReaderWhenFinished: urls.count == 1)`.
  - `.onReceive(.toggleBookshelfShortcut)`: toggle cleanly with subtle `easeInOut(duration: 0.16)` (no sluggish spring on keyboard toggle!).
  - `.onReceive(.explainSelectionShortcut)`: guard `viewModel.activeSurface == .reader` before calling `viewModel.explainSelection()`.
  - `.onChange(of: viewModel.shouldEnsureSidebarVisibleForReview)`: if `true`, set `if workspaceMode == .explainFocus { workspaceMode = .standard }` and call `viewModel.consumeEnsureSidebarVisibleForReview()`.

---

### Component 4: Native macOS Craft & Bookshelf UI (`Sources/NativeSpeakerApp/BookshelfView.swift`)

Apply these exact native macOS design-engineering rules (zero web slop, zero extra dependencies):

1. **Spatial Hierarchy & Restraint**:
   - Centered `ScrollView` with `maxWidth: 1280` and `padding(24)` so ultrawide monitors keep calm reading rhythm.
   - **No redundant top "Continue Reading" strip**: under default `Recently Read` sort, the currently active book sits first with a `1.5pt` teal state ring (`Color.accentColor.opacity(0.75)`) and quiet `Reading` badge.
   - **Header Row**: `"Bookshelf"` (`title2.weight(.semibold)`), quiet count summary (`"N items"` with `.monospacedDigit()`), inline search field with clear button, `Sort` menu, and Grid/List segmented control.
   - **Filter Pill Bar**: `All` / `PDF` / `Screenshots` / `Text` capsules with live counts (`.monospacedDigit()`), plus an inline importing pill (`ProgressView` + `importProgressText`) right beside it whenever `viewModel.isImporting` is true.
2. **Concentric Border Radius & Pure Image Outlines**:
   - Cover container: `3:4` aspect ratio (`aspectRatio(0.75, contentMode: .fit)`), `RoundedRectangle(cornerRadius: 10, style: .continuous)`.
   - Inner corner pills (`PDF` / `IMG` / `TXT`, `Reading`) inset `8pt` with `Capsule()` / `6pt` inner radius.
   - **1px Pure Image Outlines**: use `@Environment(\.colorScheme)` -> `colorScheme == .dark ? Color.white.opacity(0.10) : Color.black.opacity(0.08)` (`lineWidth: 1`) on normal covers (NEVER tinted grey/slate!).
   - **Shadows for Elevation, Borders for State**: normal covers use soft layered shadow (`radius: 8, y: 3` + `radius: 2, y: 1`); only the active `Reading` card gets the teal `1.5pt` state ring.
   - **Restrained Native Material**: use `.thinMaterial` / `.regularMaterial` ONLY on small floating cover overlays (corner format pill, hover `⋯` trigger, drag-and-drop overlay) — never on text surfaces.
3. **Cover Rendering by Kind**:
   - **PDF**: real page-1 `NSImage` with `.resizable().aspectRatio(contentMode: .fill)` clipped to `10pt` continuous rounded rect on crisp white paper backing.
   - **Screenshot / Image**: real downsampled `NSImage` with `.resizable().aspectRatio(contentMode: .fill)` aligned `.top` (`frame(..., alignment: .top)`) inside a quiet neutral frame so post/video titles stay readable.
   - **Text**: calm **Editorial Paper Cover** (soft low-contrast paper background, `2pt` muted top hairline, serif editorial title up to 3 lines, quiet divider, 4-line excerpt in secondary tone).
4. **One-Verb Interaction & Micro-Feedback**:
   - Cover + title button opens the book (`openDocumentFromBookshelf`), using a custom `ButtonStyle` with subtle press feedback (`scaleEffect(isPressed ? 0.975 : 1.0)`).
   - Hover lift on cards: `scaleEffect(isHovering ? 1.015 : 1.0)` with critically damped spring `.spring(response: 0.24, dampingFraction: 1.0)` (zero bounce).
   - Separate sibling **`★ N` capsule button** in the metadata row below the cover (and in List rows) calls `openDocumentForFavoritesReview(document)` — never overlaps the cover click target!
   - Hover-revealed `⋯` `Menu` in cover top-right (and full `.contextMenu` on the card/row) with: `Open in Reader`, `Review Favorites` (when `favoriteCount > 0`), `Rename...`, and destructive `Delete Document`.
5. **Drag-and-Drop & Modals**:
   - `.onDrop(of: [.fileURL], isTargeted: $isDropTargeted)` extracts dropped file URLs safely (`URL` or `Data`), filters supported extensions (`pdf`, `png`, `jpg`, `jpeg`, `heic`, `tiff`, `bmp`, `txt`, `md`, `text`), shows calm `.regularMaterial` dashed overlay when dragging over, and calls `viewModel.importFiles(validURLs, openInReaderWhenFinished: false)`.
   - `RenameDocumentSheet`: prefilled `TextField` with `@FocusState`, `.onSubmit` to save, **inline orange validation banner inside the sheet** on error, `Cancel` / `Save`.
   - `.confirmationDialog("Delete this document?", ...)` naming `doc.title` and reassuring `"Saved History and Favorites will remain."`.
6. **Empty States**:
   - Truly empty Library: calm `"Your Bookshelf is Empty"` card with `Load Demo Article`, `Paste Text`, `Import File`, and drag-and-drop hint.
   - Filtered/searched empty result: `"No Matching Books"` with one-click `Clear Filters` button.

---

## 3. Mandatory TDD Test Cases (`Sources/NativeSpeakerCoreChecks/main.swift`)

Write these 6 checks FIRST (using temporary directories and isolated `UserDefaults` suites — NEVER touch real macOS Keychain, live Application Support, or live network):

1. `bookshelfQueryFiltersByKindAndSearchText`:
   - Mix of PDF, Screenshot, and Text summaries.
   - Verifies `.all`, `.pdf`, `.image`, `.text` filtering and case-insensitive search matching both `title` and `excerpt`.
2. `bookshelfQuerySortsByRecentlyReadAddedFavoritesAndTitle`:
   - Verifies `.recentlyRead` (using `lastOpenedAt ?? createdAt`), `.recentlyAdded`, `.mostFavorited`, and `.title` ordering with deterministic tie-breaking.
3. `bookshelfProgressFormatterFormatsPDFAndTextProgress`:
   - Verifies PDF page `0` with count `320` -> `"Page 1 / 320"` (`fraction == nil`), page `14` of `320` -> `"Page 15 / 320"` (`fraction == 15/320`), nil pageIndex with count `12` -> `"12 pages"`, text scroll `0.424` -> `"42%"` (`fraction == 0.424`), text scroll `0.0` -> `"Not started"` (`fraction == nil`).
4. `readingStateStorePersistsBookshelfMetadataAndPreferences`:
   - Isolated `UserDefaults` suite: verifies `lastOpenedDate`, `pdfPageCount`, `BookshelfDisplayStyle` (default `.grid`, saves `.list`), `BookshelfSortOrder` (default `.recentlyRead`, saves `.mostFavorited`), and confirms `removeDocumentState(for:)` clears all 4 per-document maps cleanly.
5. `repositoryRenamesDocumentAndRejectsEmptyTitle`:
   - Creates text document in temporary repository, verifies `renameDocument` trims whitespace and persists across fresh `LocalReadingRepository` reload, and confirms whitespace-only title throws `ReadingRepositoryError.emptyDocumentTitle` without mutating the title.
6. `deletingDocumentRemovesCachedThumbnail`:
   - Creates imported document in temporary repository, writes dummy PNG to `fileStore.thumbnailURL(for: doc.id)`, calls `deleteDocument(doc)`, and verifies both imported file and thumbnail PNG are removed.

---

## 4. Verification, Packaging & Git Closure Checklist

Run all local checks BEFORE committing:

```sh
swift build
swift run NativeSpeakerCoreChecks
swift run NativeSpeakerExplainQualityChecks
swift run NativeSpeakerSmokeTests
Scripts/verify-round.sh --no-ai-validation
git grep -n '/Users/' -- '*.md' 'Docs/*.html' ':!Docs/r82-trust-safety-blueprint.md' ':!Docs/r83-sidebar-pdf-updater-blueprint.md' ':!Docs/r84-dedicated-bookshelf-blueprint.md' || true
```

Commit all R84 changes (including `Docs/r84-dedicated-bookshelf-blueprint.md`) to `main`, tag `r84-dedicated-bookshelf`, push `GIT_TERMINAL_PROMPT=0 git push origin main --tags`, **AND THEN** rebuild the desktop `.app` so the packaged `.app` timestamp is strictly newer than the latest commit:

```sh
NSR_CREATE_DESKTOP_ALIAS=1 Scripts/package-macos-app.sh
xattr -cr "dist/MurMur Reader.app" 2>/dev/null || true
codesign --verify --deep --strict "dist/MurMur Reader.app"
/usr/libexec/PlistBuddy -c "Print :CFBundleShortVersionString" -c "Print :CFBundleVersion" "dist/MurMur Reader.app/Contents/Info.plist"
stat -f "%Sm %N" "dist/MurMur Reader.app"
git log -1 --format="%ci %h %s"
```

- Confirm `Info.plist` reports `0.42.0` build `42`.
- Confirm `dist/MurMur Reader.app` timestamp is strictly newer than the latest commit.
- If the same compile or test failure persists after 2 fix attempts, STOP immediately and report the exact root cause without loosening any assertion.

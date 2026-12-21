# R90 Pure Reading & Clean Voice Upgrade — Zero-Ambiguity Implementation Blueprint

- **Round**: R90 (`r90-pure-reading-clean-voice`)
- **App Version Target**: `0.47.0` build `47` (updated in `Scripts/package-macos-app.sh` and `ReaderViewModel.swift` fallback)
- **Swift Language & Tooling Guardrail**: Swift 6.0 strict concurrency + `.enableUpcomingFeature("ExistentialAny")` (`any Error`, `Sendable`, `@MainActor`); zero third-party dependencies.
- **Visual Temperament & Frontend Craft Standard**:
  - Calm Native macOS Reader — clean spatial alignment inspired by Apple Notes, Safari Reader, and Xcode: left sidebar toggle (`sidebar.left`) anchored on the leading edge above `Library`, right inspector toggle (`sidebar.right`) anchored on the trailing edge above `Explain`, zero competing `Focus` menu duplication.
  - **Strict Frontend Craft Guardrails (`make-interfaces-feel-better` + `emil-design-eng`)**:
    1. **Spatial Consistency & Persistent Reader Identity**: toggling `Library` or `Explain` MUST keep `ReaderPane` in ONE persistent structural slot inside a single `HStack(spacing: 0)` — NEVER destroy/recreate `PDFView` or `NSTextView` across 3-col / 2-col / 1-col switches (scroll position, active selection, and PDF zoom stay 100% intact).
    2. **Motion Restraint & Reduce Motion Parity**: panel collapse/expand uses short interruptible `.easeOut(duration: 0.20)` (NEVER `easeIn`, NEVER `> 250ms`, strictly `nil` animation under `accessibilityReduceMotion`).
    3. **Toolbar Visual Calmness at Both `1320pt` and `720pt`**: removing the separate `Focus` toolbar menu while adding two compact icon-only sidebar toggles keeps the toolbar net-cleaner and uncrowded even at `720pt` MacBook half-screen width.
    4. **Zero Overflow & Stable Non-Toggled Column Width**: collapsing `Library` transfers 100% of freed width directly to `Reader` without jumping `Explain` wider; total column widths + active resize handles (`5pt` each) NEVER exceed `proxy.size.width` even at `720pt` with all 3 columns open.
- **Locked Product & Architecture Decisions (from `/grill-me` alignment)**:
  1. **Independent Left & Right Collapsible Panels (Zero-Width Pure Hide)**:
     - Both left `Library` and right `Explain` panels collapse cleanly to `0pt` (no residual icon rail) via native macOS toolbar toggle buttons (`sidebar.left` on the left, `sidebar.right` on the right), covering 3-column (`Library + Reader + Explain`), 2-column (`Reader + Explain` or `Library + Reader`), and 1-column Pure Reader (`Reader` only).
     - Both collapsed/expanded states persist across restarts via `@AppStorage` (defaulting to `true` / `true` for fresh installs). `Explain Focus` (full-window review) remains ephemeral (`@State`) so cold start never locks the user out of reading.
  2. **Toolbar Simplification — Merge `Focus` Menu into `Layout`**:
     - Remove the separate `Focus` toolbar menu (eliminating the `Layout > Reading Focus` vs `Focus > Reader Focus` naming collision).
     - Toolbar in Reader mode becomes: Leading (`[sidebar.left]`, `[Bookshelf]`) ··· Trailing (`[Layout]`, `[Paste Text]`, `[Import]`, `[Settings]`, `[sidebar.right]`).
     - In `Bookshelf` mode, `[sidebar.left]`, `[Layout]`, and `[sidebar.right]` remain hidden.
     - `Layout` menu contains:
       - Top section: saved proportion presets (`Reading Focus`, `Balanced`, `Review Mode`, `Split Screen`) + `Custom Layout` (`Save Current Layout` / `Custom`). Switching a proportion preset **respects current panel visibility** (does NOT force a collapsed `Library` back open; only exits `Explain Focus` if active).
       - Bottom `Workspace` section: `All Panels` (restores 3-col), `Pure Reader` (hides both `Library` and `Explain`), `Explain Focus` (full-window `ExplanationPanel`).
  3. **Smart Auto-Expand & Non-Disruptive Book Switching**:
     - Switching books via `Bookshelf (⌘0)` preserves the user's current `isLibraryVisible` / `isExplainVisible` choices.
     - Triggering `Explain ⌘↩` while `Explain` is collapsed automatically expands `Explain` (`isExplainVisible = true`) without reopening a collapsed `Library`.
     - Clicking a book's `★ N` favorites badge in `Bookshelf` (`shouldEnsureSidebarVisibleForReview`) exits `Explain Focus` and expands `Library` (`isLibraryVisible = true`) so the book's expanded favorites tree is immediately visible.
  4. **MacBook Half-Screen Window Ergonomics (`720pt` minWidth)**:
     - Lower main window `minWidth` in `RootView.swift` from `980` to `720` (`minHeight: 640` unchanged), backed by a pure, unit-tested `WorkspaceLayoutCalculator` in `NativeSpeakerCore` that guarantees zero horizontal overflow at `720pt` across 1-col, 2-col, and 3-col modes.
  5. **Keyboard Shortcuts & `Esc` Stop Speech**:
     - Menu bar + global shortcuts (Reader surface only, disabled while modal sheets are presented):
       - `⌘\` — Toggle Library Sidebar
       - `⌥⌘\` — Toggle Explain Panel
       - `⇧⌘R` — Toggle Pure Reader (lossless round-trip: remembers the previous non-pure `(library, explain)` tuple and restores it on second press!)
       - `⌥⌘L` — Listen to Selection (toggles speech for active selection, or stops active speech if nothing selected)
     - `Esc` local key monitor: immediately stops active or loading speech without requiring the user to hunt for the speaker button, while never breaking sheet dismissal, popovers, or editable text fields.
  6. **Clean Gemini Voice Synthesis (Root-Cause Fix + Fallback + Cache v2)**:
     - Remove `"Read aloud (\(directives)):\n\n"` from `GeminiTextPart.text` in `SpeechSynthesisClient.swift` — `parts[0].text` MUST be **strictly verbatim user text** so Gemini 3.8 TTS never reads English delivery instructions aloud before the selected passage.
     - Send accent/style/emotion directives via Gemini 3.8's structured `parts[0].speechMetadata = { "style": "..." }` field (omitted upfront for legacy `2.5` models).
     - Add automatic 1-time HTTP 400 retry fallback omitting `speechMetadata` whenever a Gemini model or proxy rejects `speechMetadata` (`"speechmetadata"`, `"speech_metadata"`, `"unknown name"`, or `"invalid json payload"`), still sending pure verbatim `text` with zero spoken prefix.
     - Bump Gemini's cache namespace in `SpeechAudioCache.cacheKey(...)` to `"gemini-v2"` (keeping OpenAI/xAI/Custom cache keys intact) so old cached WAV files containing `"Read aloud..."` are immediately bypassed after updating.
- **Out of Scope (Do NOT implement in R90)**:
  - Adding an icon rail / mini-sidebar mode or floating hover-to-peek sidebar drawer.
  - Modifying `ReadingDocument`'s 8-field `Library.json` schema, `KeychainStore` service (`"NativeSpeakerReader"`), `BUNDLE_ID`, or `Application Support` directory name.
  - Adding third-party SwiftPM dependencies or altering non-Gemini TTS request formats (OpenAI, xAI Grok, Custom, System Offline).
  - Full-app i18n (`Localizable.xcstrings`) or `Docs/dashboard.html` redesign.

---

## 1. Exact File Change List

### New Files (`NativeSpeakerCore`)
1. `Sources/NativeSpeakerCore/WorkspaceLayout.swift` — Pure, `Sendable`, unit-tested column-width and proportion calculator (`WorkspaceColumnBounds`, `WorkspaceColumnConstraints`, `WorkspaceColumnProportions`, `WorkspacePanelVisibility`, `WorkspaceColumnWidths`, `WorkspaceLayoutCalculator`) supporting all 4 visibility combinations (`3-col`, `Reader+Explain`, `Library+Reader`, `Pure Reader`), exact `5pt` divider accounting, `720pt` narrow-window floor scaling, and hidden-column proportion preservation during 2-column handle drags.

### Modified Code Files (`NativeSpeakerCore`)
2. `Sources/NativeSpeakerCore/SpeechSynthesisClient.swift` — Refactor `synthesizeGemini` so `GeminiTextPart.text` is strictly verbatim `text`, pass style/accent/emotion directives via optional `speechMetadata: GeminiSpeechMetadata?` (`{ "style": "..." }`, omitted for legacy `2.5` models), and auto-retry once without `speechMetadata` on HTTP 400 schema rejection (`isSpeechMetadataRejection(_:)`).
3. `Sources/NativeSpeakerCore/SpeechAudioCache.swift` — Add `public static let geminiCacheNamespace = "gemini-v2"` and use it for `.gemini` inside `cacheKey(...)` so previously cached dirty Gemini audio clips are automatically bypassed without wiping clean OpenAI/xAI/Custom caches.

### Modified Code Files (`NativeSpeakerApp`)
4. `Sources/NativeSpeakerApp/LayoutPreset.swift` — Wire `LayoutPreset` column bounds & proportions directly to `NativeSpeakerCore`'s `WorkspaceColumnBounds`, `WorkspaceColumnConstraints`, and `WorkspaceColumnProportions`; remove obsolete `WorkspaceMode` enum (replaced by persistent panel visibility + ephemeral `isExplainFocus`).
5. `Sources/NativeSpeakerApp/NativeSpeakerReaderApp.swift` — Register macOS menu bar commands and shortcuts: `Listen to Selection` (`⌥⌘L`), `Toggle Library Sidebar` (`⌘\`), `Toggle Explain Panel` (`⌥⌘\`), and `Toggle Pure Reader` (`⇧⌘R`) posting `Notification.Name` notifications alongside existing `⌘↩` and `⌘0`.
6. `Sources/NativeSpeakerApp/ContentView.swift` —
   - Add persisted `@AppStorage` flags (`isLibraryVisible = true`, `isExplainVisible = true`), ephemeral `@State private var isExplainFocus = false`, and `@State private var prePureReaderPanelState = WorkspacePanelVisibility(isLibraryVisible: true, isExplainVisible: true)`.
   - Replace `standardWorkspace` / `readerFocusWorkspace` switch with ONE persistent `readingWorkspace` `HStack(spacing: 0)` keeping `ReaderPane` identity stable across all collapse/expand transitions, powered by `WorkspaceLayoutCalculator`.
   - Update toolbar: add leading `[sidebar.left]` icon toggle next to `Bookshelf`, remove `Focus` toolbar menu, add `Workspace` section (`All Panels`, `Pure Reader`, `Explain Focus`) inside `Layout` menu, add trailing `[sidebar.right]` icon toggle at the far right edge, and add crisp `ToolbarHint` entries for both sidebar buttons.
   - Preserve collapsed states when switching `Layout` proportion presets or switching books from `Bookshelf`; auto-expand `Explain` when `viewModel.isExplaining` turns `true`; auto-expand `Library` (and exit `Explain Focus`) on `shouldEnsureSidebarVisibleForReview`.
   - Handle `.listenSelectionShortcut`, `.toggleLibrarySidebarShortcut`, `.toggleExplainPanelShortcut`, `.togglePureReaderShortcut`, and add a clean lifecycle-managed macOS `NSEvent.addLocalMonitorForEvents(matching: .keyDown)` for `Esc` stop-speech protection.
7. `Sources/NativeSpeakerApp/RootView.swift` — Lower main window `minWidth` from `980` to `720` (`minHeight: 640` unchanged) on both SwiftUI `.frame(minWidth:minHeight:)` and `WindowStateRestorer`.
8. `Sources/NativeSpeakerApp/ReaderViewModel.swift` — Bump fallback app version/build strings from `"0.46.0"` / `"46"` to `"0.47.0"` / `"47"`.
9. `Scripts/package-macos-app.sh` — Bump `VERSION="0.47.0"` and `BUILD_NUMBER="${NSR_BUILD_NUMBER:-47}"`.

### Tests (`NativeSpeakerCoreChecks`)
10. `Sources/NativeSpeakerCoreChecks/main.swift` — Update existing Gemini TTS assertions (if needed) and add **5 new deterministic TDD checks** covering `WorkspaceLayoutCalculator` (all 4 visibility modes, `720pt` half-screen zero-overflow, 2-col drag preserving hidden column proportion, `Pure Reader` toggle round-trip), Gemini verbatim `text` + `speechMetadata.style`, legacy `2.5` omission & HTTP 400 `speechMetadata` retry fallback, and `SpeechAudioCache` `gemini-v2` cache key invalidation.

### Documentation (Lightweight Cadence + Syncing `Focus` -> `Layout` & `0.47.0`)
11. `STATE.md` — Update snapshot to R90 (`0.47.0` build `47`, tag `r90-pure-reading-clean-voice`).
12. `Docs/maintenance-log.md` — Prepend concise R90 log entry.
13. `README.md` — Update version (`0.47.0` build `47`), collapsible left/right panels, merged `Layout` menu (`All Panels` / `Pure Reader` / `Explain Focus`), shortcuts (`⌘\`, `⌥⌘\`, `⇧⌘R`, `⌥⌘L`, `Esc`), and clean Gemini TTS note.
14. `Docs/manual-app-smoke-test.md` — Update layout/focus/voice manual verification checklist for R90 (`0.47.0` build `47`).
15. `Docs/friend-beta-test-guide.md`, `Docs/friend-beta-handoff-message.md`, `Docs/technical-tester-quickstart.md` — Sync `0.46.0` → `0.47.0` build `47` and replace any stale `Focus` menu wording with the new collapsible sidebar buttons + `Layout` menu.

---

## 2. Interface Contracts & Exact Behavior

### Component 1: `Sources/NativeSpeakerCore/WorkspaceLayout.swift`

```swift
import CoreGraphics
import Foundation

public struct WorkspaceColumnBounds: Equatable, Sendable {
    public let min: CGFloat
    public let ideal: CGFloat
    public let max: CGFloat

    public init(min: CGFloat, ideal: CGFloat, max: CGFloat) {
        self.min = min
        self.ideal = ideal
        self.max = max
    }
}

public struct WorkspaceColumnConstraints: Equatable, Sendable {
    public let sidebar: WorkspaceColumnBounds
    public let reader: WorkspaceColumnBounds
    public let inspector: WorkspaceColumnBounds

    public init(
        sidebar: WorkspaceColumnBounds,
        reader: WorkspaceColumnBounds,
        inspector: WorkspaceColumnBounds
    ) {
        self.sidebar = sidebar
        self.reader = reader
        self.inspector = inspector
    }
}

public struct WorkspaceColumnProportions: Equatable, Sendable {
    public let sidebar: CGFloat
    public let reader: CGFloat
    public let inspector: CGFloat

    public static let defaultBalanced = WorkspaceColumnProportions(sidebar: 0.15, reader: 0.55, inspector: 0.30)

    public init(sidebar: CGFloat, reader: CGFloat, inspector: CGFloat) {
        self.sidebar = sidebar
        self.reader = reader
        self.inspector = inspector
    }

    public init?(rawValue: String) {
        let values = rawValue
            .split(separator: ",")
            .compactMap { Double($0.trimmingCharacters(in: .whitespacesAndNewlines)) }
            .map { CGFloat($0) }
        guard values.count == 3, values.allSatisfy({ $0.isFinite && $0 >= 0 }) else {
            return nil
        }
        let sum = values[0] + values[1] + values[2]
        guard sum > 0 else { return nil }
        self.init(sidebar: values[0], reader: values[1], inspector: values[2])
    }

    public var rawValue: String {
        let normalized = normalized()
        return [normalized.sidebar, normalized.reader, normalized.inspector]
            .map { String(format: "%.4f", Double($0)) }
            .joined(separator: ",")
    }

    public func normalized() -> WorkspaceColumnProportions {
        let safeSidebar = max(0, sidebar)
        let safeReader = max(0, reader)
        let safeInspector = max(0, inspector)
        let total = safeSidebar + safeReader + safeInspector
        guard total > 0 else { return .defaultBalanced }
        return WorkspaceColumnProportions(
            sidebar: safeSidebar / total,
            reader: safeReader / total,
            inspector: safeInspector / total
        )
    }
}

public struct WorkspacePanelVisibility: Equatable, Sendable {
    public var isLibraryVisible: Bool
    public var isExplainVisible: Bool

    public init(isLibraryVisible: Bool = true, isExplainVisible: Bool = true) {
        self.isLibraryVisible = isLibraryVisible
        self.isExplainVisible = isExplainVisible
    }

    public var isPureReader: Bool {
        !isLibraryVisible && !isExplainVisible
    }

    public var isAllPanelsVisible: Bool {
        isLibraryVisible && isExplainVisible
    }

    public var activeDividerCount: Int {
        (isLibraryVisible ? 1 : 0) + (isExplainVisible ? 1 : 0)
    }
}

public struct WorkspaceColumnWidths: Equatable, Sendable {
    public let sidebar: CGFloat
    public let reader: CGFloat
    public let inspector: CGFloat

    public init(sidebar: CGFloat, reader: CGFloat, inspector: CGFloat) {
        self.sidebar = sidebar
        self.reader = reader
        self.inspector = inspector
    }
}

public enum WorkspaceLayoutCalculator {
    public static let dividerWidth: CGFloat = 5
    public static let hardFloorSidebar: CGFloat = 120
    public static let hardFloorReader: CGFloat = 260
    public static let hardFloorInspector: CGFloat = 220

    public static func widths(
        totalWidth: CGFloat,
        proportions: WorkspaceColumnProportions,
        constraints: WorkspaceColumnConstraints,
        visibility: WorkspacePanelVisibility
    ) -> WorkspaceColumnWidths

    public static func adjustedProportions(
        startWidths: WorkspaceColumnWidths,
        baseProportions: WorkspaceColumnProportions,
        sidebarDelta: CGFloat,
        inspectorDelta: CGFloat,
        totalWidth: CGFloat,
        constraints: WorkspaceColumnConstraints,
        visibility: WorkspacePanelVisibility
    ) -> WorkspaceColumnProportions
}
```

#### Exact Width Calculation Rules (`WorkspaceLayoutCalculator.widths`)
Let `clampedTotal = max(0, totalWidth.rounded(.down))` and `dividerSpace = CGFloat(visibility.activeDividerCount) * dividerWidth` and `available = max(0, clampedTotal - dividerSpace)`. Let `norm = proportions.normalized()`.

1. **Pure Reader (`!isLibraryVisible && !isExplainVisible`)**:
   - Return `WorkspaceColumnWidths(sidebar: 0, reader: available, inspector: 0)`.
2. **Reader + Explain (`!isLibraryVisible && isExplainVisible`, 1 divider = 5pt)**:
   - Goal: **100% of freed Library width goes straight to Reader**, keeping `Explain` stable at its expected width.
   - `rawInspector = available * norm.inspector`
   - If `available >= constraints.reader.min + constraints.inspector.min`:
     - `inspector = clamp(rawInspector, constraints.inspector.min...constraints.inspector.max).rounded()`
     - If `available - inspector < constraints.reader.min`: `inspector = max(constraints.inspector.min, available - constraints.reader.min).rounded()`
     - `reader = available - inspector`
   - Else (narrow window such as `720pt` half-screen):
     - `floorInspector = min(constraints.inspector.min, max(hardFloorInspector, (available * 0.36).rounded()))`
     - `floorReader = min(constraints.reader.min, max(hardFloorReader, available - floorInspector))`
     - If `floorInspector + floorReader <= available`:
       - `maxInspector = min(constraints.inspector.max, available - floorReader)`
       - `inspector = clamp(rawInspector, floorInspector...max(floorInspector, maxInspector)).rounded()`
       - `reader = available - inspector`
     - Else (extremely tight width < 480pt):
       - `inspector = (available * 0.42).rounded()`, `reader = available - inspector`
   - Return `WorkspaceColumnWidths(sidebar: 0, reader: reader, inspector: inspector)`.
3. **Library + Reader (`isLibraryVisible && !isExplainVisible`, 1 divider = 5pt)**:
   - Exact symmetric mirror:
   - `rawSidebar = available * norm.sidebar`
   - If `available >= constraints.sidebar.min + constraints.reader.min`:
     - `sidebar = clamp(rawSidebar, constraints.sidebar.min...constraints.sidebar.max).rounded()`
     - If `available - sidebar < constraints.reader.min`: `sidebar = max(constraints.sidebar.min, available - constraints.reader.min).rounded()`
     - `reader = available - sidebar`
   - Else (narrow window):
     - `floorSidebar = min(constraints.sidebar.min, max(hardFloorSidebar, (available * 0.24).rounded()))`
     - `floorReader = min(constraints.reader.min, max(hardFloorReader, available - floorSidebar))`
     - If `floorSidebar + floorReader <= available`:
       - `maxSidebar = min(constraints.sidebar.max, available - floorReader)`
       - `sidebar = clamp(rawSidebar, floorSidebar...max(floorSidebar, maxSidebar)).rounded()`
       - `reader = available - sidebar`
     - Else:
       - `sidebar = (available * 0.25).rounded()`, `reader = available - sidebar`
   - Return `WorkspaceColumnWidths(sidebar: sidebar, reader: reader, inspector: 0)`.
4. **All 3 Columns (`isLibraryVisible && isExplainVisible`, 2 dividers = 10pt)**:
   - If `available >= constraints.sidebar.min + constraints.reader.min + constraints.inspector.min`:
     - `sidebar = clamp(available * norm.sidebar, constraints.sidebar.min...constraints.sidebar.max)`
     - `inspector = clamp(available * norm.inspector, constraints.inspector.min...constraints.inspector.max)`
     - `reader = available - sidebar - inspector`
     - If `reader < constraints.reader.min`: reduce `inspector` down to `constraints.inspector.min` first, then `sidebar` down to `constraints.sidebar.min`.
     - Round `sidebar` and `inspector`, set `reader = available - sidebar - inspector` so **`sidebar + reader + inspector == available` EXACTLY**.
   - Else (narrow window such as `720pt` with all 3 columns open):
     - `minS = min(constraints.sidebar.min, hardFloorSidebar)`
     - `minI = min(constraints.inspector.min, hardFloorInspector)`
     - `minR = min(constraints.reader.min, hardFloorReader)`
     - If `available >= minS + minR + minI`:
       - Distribute `extra = available - (minS + minR + minI)` proportionally by `norm` (`sidebar = (minS + extra * norm.sidebar).rounded()`, `inspector = (minI + extra * norm.inspector).rounded()`, clamp to `constraints.*.max`, `reader = available - sidebar - inspector`).
     - Else:
       - Proportional split `sidebar = (available * norm.sidebar).rounded()`, `inspector = (available * norm.inspector).rounded()`, `reader = max(0, available - sidebar - inspector)`.
   - **Strict Invariant (verified in TDD across ALL 4 modes and widths `600...1800`)**:
     `widths.sidebar + widths.reader + widths.inspector + dividerSpace == clampedTotal` (never overflows `totalWidth`!).

#### Exact Drag Rules (`WorkspaceLayoutCalculator.adjustedProportions`)
- Computes proposed visible widths from `startWidths` + `sidebarDelta` / `inspectorDelta`, constrains them using the same effective min/max bounds for the active `visibility` so visible columns never overflow `available`, and maps back to `WorkspaceColumnProportions`:
  - **3-col**: `sidebar / available`, `reader / available`, `inspector / available`.
  - **Reader + Explain (`!left && right`)**: preserve `hiddenSidebar = clamp(baseProportions.normalized().sidebar, 0.08...0.30)`. Map visible `inspector` and `reader` into remaining `(1 - hiddenSidebar)`:
    - `nextInspector = (proposedInspector / available) * (1 - hiddenSidebar)` (or equivalently keep `inspectorRatio = clampedInspector / available`, wait — because `widths()` computes `available * norm.inspector` directly in 2-col mode, store `inspector = clamp(clampedInspector / available, 0.12...(1 - hiddenSidebar - 0.15))`, `sidebar = hiddenSidebar`, `reader = max(0.10, 1 - hiddenSidebar - inspector)`!).
    - Verify round-trip! Plugging that returned `WorkspaceColumnProportions` straight back into `widths(...)` reproduces `clampedInspector` to within `±1pt`!!
  - **Library + Reader (`left && !right`)**: exact symmetric mirror preserving `hiddenInspector = clamp(baseProportions.normalized().inspector, 0.15...0.45)`, setting `sidebar = clamp(clampedSidebar / available, 0.08...(1 - hiddenInspector - 0.15))`, `reader = max(0.10, 1 - hiddenInspector - sidebar)`.
  - **Pure Reader**: returns `baseProportions.normalized()` unchanged.

---

### Component 2: Clean Verbatim Gemini TTS (`SpeechSynthesisClient.swift` & `SpeechAudioCache.swift`)

#### `Sources/NativeSpeakerCore/SpeechSynthesisClient.swift`
1. Replace `GeminiTextPart`:
   ```swift
   private struct GeminiSpeechMetadata: Encodable {
       let style: String
   }

   private struct GeminiTextPart: Encodable {
       let text: String
       let speechMetadata: GeminiSpeechMetadata?
   }
   ```
   (Swift's synthesized `Encodable` omits `speechMetadata` when `nil`.)
2. In `synthesizeGemini(_:text:apiKey:)`:
   - Build `styleDirective`:
     ```swift
     var directives = [
         "\(request.accent.title) accent",
         "\(request.style.promptGuidance) tone"
     ]
     if let hint = request.emotionHint?.trimmingCharacters(in: .whitespacesAndNewlines), !hint.isEmpty {
         directives.append(hint)
     }
     let styleDirective = directives.joined(separator: ", ")
     ```
   - Determine whether to attach structured metadata:
     ```swift
     let supportsSpeechMetadata = !cleanModel.lowercased().contains("2.5")
     ```
   - **CRITICAL RULE**: `GeminiTextPart.text` MUST ALWAYS be pure verbatim `text` — NEVER `"Read aloud (...): ..."` or any wrapper text!
   - Build helper `makeGeminiURLRequest(endpoint:apiKey:text:voiceName:styleDirective:)` and execute:
     ```swift
     let data: Data
     do {
         let primaryRequest = try makeGeminiURLRequest(
             endpoint: endpoint,
             apiKey: apiKey,
             text: text,
             voiceName: voiceName,
             styleDirective: supportsSpeechMetadata ? styleDirective : nil
         )
         data = try await executeRequest(primaryRequest, engine: .gemini)
     } catch SpeechSynthesisError.requestFailed(400, let message)
         where supportsSpeechMetadata && Self.isSpeechMetadataRejection(message) {
         let fallbackRequest = try makeGeminiURLRequest(
             endpoint: endpoint,
             apiKey: apiKey,
             text: text,
             voiceName: voiceName,
             styleDirective: nil
         )
         data = try await executeRequest(fallbackRequest, engine: .gemini)
     }
     ```
   - `internal static func isSpeechMetadataRejection(_ message: String) -> Bool`:
     Returns `true` when `message.lowercased()` contains any of: `"speechmetadata"`, `"speech_metadata"`, `"unknown name"`, `"invalid json payload"`.
   - Zero changes to `synthesizeOpenAICompatible`, `synthesizeXAIGrok`, or offline `AVSpeechSynthesizer`.

#### `Sources/NativeSpeakerCore/SpeechAudioCache.swift`
- Add `public static let geminiCacheNamespace = "gemini-v2"`.
- In `SpeechAudioCache.cacheKey(...)`:
  ```swift
  let engineNamespace = engine == .gemini ? Self.geminiCacheNamespace : engine.rawValue
  let components = [
      engineNamespace,
      style.rawValue,
      accent.rawValue,
      rate.rawValue,
      model,
      voice,
      text,
      emotionHint ?? ""
  ]
  ```
- This immediately bypasses any previously cached Gemini WAV clips containing the spoken `"Read aloud..."` prefix while keeping OpenAI, xAI Grok, and Custom audio caches intact.

---

### Component 3: Toolbar, Merged `Layout` Menu, Persistent Reader Workspace & Keyboard Controls

#### `Sources/NativeSpeakerApp/NativeSpeakerReaderApp.swift`
Add to `.commands`:
```swift
CommandGroup(after: .newItem) {
    Button("Explain Selection") {
        NotificationCenter.default.post(name: .explainSelectionShortcut, object: nil)
    }
    .keyboardShortcut(.return, modifiers: [.command])

    Button("Listen to Selection") {
        NotificationCenter.default.post(name: .listenSelectionShortcut, object: nil)
    }
    .keyboardShortcut("l", modifiers: [.option, .command])

    Divider()

    Button("Toggle Bookshelf") {
        NotificationCenter.default.post(name: .toggleBookshelfShortcut, object: nil)
    }
    .keyboardShortcut("0", modifiers: [.command])
}
CommandGroup(after: .sidebar) {
    Button("Toggle Library Sidebar") {
        NotificationCenter.default.post(name: .toggleLibrarySidebarShortcut, object: nil)
    }
    .keyboardShortcut("\\", modifiers: [.command])

    Button("Toggle Explain Panel") {
        NotificationCenter.default.post(name: .toggleExplainPanelShortcut, object: nil)
    }
    .keyboardShortcut("\\", modifiers: [.option, .command])

    Button("Toggle Pure Reader") {
        NotificationCenter.default.post(name: .togglePureReaderShortcut, object: nil)
    }
    .keyboardShortcut("r", modifiers: [.shift, .command])
}
```
Define matching `Notification.Name` constants (`listenSelectionShortcut`, `toggleLibrarySidebarShortcut`, `toggleExplainPanelShortcut`, `togglePureReaderShortcut`) cleanly in a shared internal extension (or consistently across `NativeSpeakerReaderApp.swift` and `ContentView.swift` using `"NativeSpeakerListenSelectionShortcut"`, `"NativeSpeakerToggleLibrarySidebarShortcut"`, `"NativeSpeakerToggleExplainPanelShortcut"`, `"NativeSpeakerTogglePureReaderShortcut"`).

#### `Sources/NativeSpeakerApp/ContentView.swift`
1. **State & Persistence**:
   - `@AppStorage("NativeSpeakerReader.isLibrarySidebarVisible") private var isLibraryVisible = true`
   - `@AppStorage("NativeSpeakerReader.isExplainPanelVisible") private var isExplainVisible = true`
   - `@State private var isExplainFocus = false`
   - `@State private var prePureReaderPanelState = WorkspacePanelVisibility(isLibraryVisible: true, isExplainVisible: true)`
   - `@Environment(\.accessibilityReduceMotion) private var reduceMotion`
   - `#if os(macOS) @State private var escapeKeyMonitor: Any? #endif`
2. **Persistent Workspace Body**:
   - When `isExplainFocus`: show `explainFocusWorkspace` (`ExplanationPanel` full width).
   - Otherwise: show ONE `readingWorkspace` containing `GeometryReader` → `HStack(spacing: 0)`:
     - `if isLibraryVisible`:
       - `LibrarySidebar(viewModel: viewModel).frame(width: widths.sidebar)`
       - `ColumnResizeHandle(label: "Resize Library", ...)`
     - `ReaderPane(...).frame(width: widths.reader)` (NEVER inside an `if/else` branch! Same structural view identity whether 1-col, 2-col, or 3-col!)
     - `if isExplainVisible`:
       - `ColumnResizeHandle(label: "Resize Explain", ...)`
       - `ExplanationPanel(viewModel: viewModel) { showingSettings = true }.frame(width: widths.inspector)`
   - Smooth, interruptible panel animation: `.animation(reduceMotion ? nil : .easeOut(duration: 0.20), value: panelVisibility)` and `.animation(reduceMotion ? nil : .easeOut(duration: 0.22), value: layoutPresetRawValue)`.
3. **Toolbar (Reader vs Bookshelf)**:
   - `ToolbarItemGroup(placement: .navigation)`:
     - When `viewModel.activeSurface == .reader`:
       1. Left Sidebar Toggle Button (`sidebar.left`):
          - Action: `toggleLibrarySidebar()` (if `isExplainFocus`, exits `isExplainFocus` and sets `isLibraryVisible = true`; otherwise toggles `isLibraryVisible`).
          - Visual state: icon-only `Image(systemName: "sidebar.left")` with `.foregroundStyle(isLibraryVisible && !isExplainFocus ? Color.teal : Color.secondary)` (or calm primary/secondary contrast that stays crisp in both Light and Dark macOS appearances).
          - `.help("Toggle Library Sidebar (⌘\\)")`, `.accessibilityLabel(isLibraryVisible && !isExplainFocus ? "Hide Library Sidebar" : "Show Library Sidebar")`, `.toolbarHint(.toggleLibrary, activeHint: $toolbarHint)`.
       2. Existing `Bookshelf` button (`⌘0`).
     - When `viewModel.activeSurface == .bookshelf`:
       - Existing `Reader` button (`⌘0`) only (NO sidebar toggle).
   - `ToolbarItemGroup` (trailing):
     - When `viewModel.activeSurface == .reader`: `layoutMenu` (NO separate `focusMenu`!).
     - `importActions` (`Paste Text`, `Import`, `Settings`).
     - When `viewModel.activeSurface == .reader`:
       - Right Explain Toggle Button (`sidebar.right`) placed at the far trailing edge:
         - Action: `toggleExplainPanel()` (if `isExplainFocus`, exits `isExplainFocus` and keeps `isExplainVisible = true`; otherwise toggles `isExplainVisible`).
         - Visual state: icon-only `Image(systemName: "sidebar.right")` with matching active tint (`isExplainVisible || isExplainFocus ? Color.teal : Color.secondary`).
         - `.help("Toggle Explain Panel (⌥⌘\\)")`, `.accessibilityLabel(isExplainVisible || isExplainFocus ? "Hide Explain Panel" : "Show Explain Panel")`, `.toolbarHint(.toggleExplain, activeHint: $toolbarHint)`.
4. **Merged `Layout` Menu**:
   - Top section (Proportion Presets):
     - `ForEach(LayoutPreset.builtInCases)` (`Reading Focus`, `Balanced`, `Review Mode`, `Split Screen`): sets `draftLayoutProportions = nil`, `layoutPresetRawValue = preset.rawValue`, `isExplainFocus = false` — **DOES NOT overwrite `isLibraryVisible` or `isExplainVisible`!**
     - `Divider()`, `"Custom Layout"`, `Save Current Layout`, `Custom` (if saved) / `No Custom Saved`.
   - `Divider()`
   - Bottom section (`Workspace`):
     - `Text("Workspace").font(.caption).foregroundStyle(.secondary)`
     - `All Panels` (`rectangle.split.3x1`, checkmark when `!isExplainFocus && isLibraryVisible && isExplainVisible`): sets `isExplainFocus = false`, `isLibraryVisible = true`, `isExplainVisible = true`.
     - `Pure Reader` (`book.pages`, checkmark when `!isExplainFocus && !isLibraryVisible && !isExplainVisible`): calls `togglePureReader()`.
     - `Explain Focus` (`sparkles`, checkmark when `isExplainFocus`): sets `isExplainFocus = true`.
5. **Smart Auto-Expand & Shortcuts**:
   - `togglePureReader()`:
     - If `!isExplainFocus && panelVisibility.isPureReader`:
       - Restore `isLibraryVisible = prePureReaderPanelState.isLibraryVisible`, `isExplainVisible = prePureReaderPanelState.isExplainVisible` (guaranteeing at least one panel opens; if both were false, restore `(true, true)`).
     - Else:
       - If `!isExplainFocus && !panelVisibility.isPureReader`, save `prePureReaderPanelState = panelVisibility`.
       - Set `isExplainFocus = false`, `isLibraryVisible = false`, `isExplainVisible = false`.
   - `onChange(of: viewModel.isExplaining)`:
     - When `isExplaining == true && !isExplainVisible && !isExplainFocus`: set `isExplainVisible = true` (leaving `isLibraryVisible` untouched!).
   - `onChange(of: viewModel.shouldEnsureSidebarVisibleForReview)`:
     - When `true`: set `isExplainFocus = false`, `isLibraryVisible = true`, then `viewModel.consumeEnsureSidebarVisibleForReview()`.
   - `.listenSelectionShortcut`:
     - Guard `viewModel.activeSurface == .reader && !showingSettings && !showingTextImport && !showingUpdateSheet`.
     - If `!viewModel.selectedText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty`: `viewModel.toggleSpeak(text: viewModel.selectedText, id: "selection")`.
     - Else if `viewModel.speechService.isSpeaking || viewModel.speechService.loadingSpeechID != nil`: `viewModel.stopSpeech()`.
   - `Esc` local key monitor (`onAppear` / `onDisappear`, `#if os(macOS)`):
     - Check `event.keyCode == 53` and `event.modifierFlags.intersection([.command, .option, .control]).isEmpty`.
     - Check `viewModel.speechService.isSpeaking || viewModel.speechService.loadingSpeechID != nil`.
     - Check `!showingSettings && !showingTextImport && !showingUpdateSheet`.
     - Check `let keyWindow = NSApp.keyWindow`; if `keyWindow?.sheets.isEmpty == false`, pass `event` through untouched.
     - Otherwise call `viewModel.stopSpeech()`. If `(keyWindow?.firstResponder as? NSTextView)?.isEditable == true` or `keyWindow?.childWindows?.contains(where: { $0.isVisible }) == true` (e.g., an open popover), return `event` so the editable field/popover handles Esc natively too; otherwise return `nil` (suppressing macOS beep).
     - Remove monitor reliably in `onDisappear`.

#### `Sources/NativeSpeakerApp/RootView.swift`
- Update `.frame(minWidth: 720, minHeight: 640)` and `WindowStateRestorer(..., minimumSize: .init(width: 720, height: 640))`.

---

## 3. Mandatory TDD Test Cases (`Sources/NativeSpeakerCoreChecks/main.swift`)

Write these **5 new deterministic TDD checks FIRST** (and update `onlineSpeechSynthesisClientFormatsRequestsAndRedactsErrors` / `openSpeechModelAndVoiceDecoupleGenderFromStyleAndTargetGemini38FlashLite` where they inspect Gemini's JSON request payload — 100% isolated temp dirs, `StubURLProtocol`, ZERO real Keychain, live Application Support, or live network calls):

1. `workspaceLayoutCalculatorHandlesAllVisibilityModesAndHalfScreen720WithoutOverflow`:
   - Tests all 4 `WorkspacePanelVisibility` combinations across all 5 `LayoutPreset` constraint profiles at `1320pt`, `980pt`, and **`720pt`** (MacBook half-screen).
   - Verifies exact pixel sum invariant (`sidebar + reader + inspector + activeDividerCount * 5 == totalWidth`), zero negative widths, and zero overflow at `720pt` even in 3-column mode.
   - Verifies collapsing `Library` at `1320pt` (`Balanced`) transfers freed width to `Reader` (`reader` increases by `~195-205pt`) while `Explain` stays stable (within `±5pt` of its 3-column width).
   - Verifies `Pure Reader` gives `reader == totalWidth`, `sidebar == 0`, `inspector == 0`, `activeDividerCount == 0`.
2. `workspaceLayoutCalculator2ColumnDragPreservesHiddenColumnProportion`:
   - Starts in `Reader + Explain` (`isLibraryVisible == false, isExplainVisible == true`) with `Balanced` (`0.15, 0.55, 0.30`) at `1320pt`.
   - Applies a drag making `Explain` wider (`inspectorDelta: 60`), verifies returned `WorkspaceColumnProportions` preserves `sidebar == 0.15` (within `0.01`), sums to `1.0`, and round-trips through `widths(...)` to reproduce the dragged `Explain` width within `±2pt`.
   - Repeats symmetrically for `Library + Reader` (`isLibraryVisible == true, isExplainVisible == false`), verifying hidden `inspector` proportion stays preserved.
3. `geminiTTSRequestUsesVerbatimTextAndStructuredSpeechMetadata`:
   - Uses `StubURLProtocol` with `gemini-3.8-flash-lite-tts`, `accent: .uk`, `style: .warmNarrative`, `emotionHint: "gentle irony"`, `text: "Ohhhh, I didn't realize you meant that!"`.
   - Asserts `contents[0].parts[0].text == "Ohhhh, I didn't realize you meant that!"` (EXACT verbatim match — MUST NOT contain `"Read aloud"`, `"accent"`, or `"tone"`!).
   - Asserts `contents[0].parts[0].speechMetadata.style` contains `"UK English accent"`, `"storyteller"`, and `"gentle irony"`.
4. `geminiTTSOmitsSpeechMetadataForLegacy25AndRetriesOn400SchemaRejection`:
   - Part A: Calls `gemini-2.5-flash-preview-tts` — asserts ONLY 1 HTTP request is made, `parts[0].text` is pure verbatim `text`, and `parts[0]["speechMetadata"] == nil`.
   - Part B: Calls `gemini-3.8-flash-lite-tts` where Stub #1 returns HTTP `400` `{"error": {"message": "Invalid JSON payload received. Unknown name \"speechMetadata\" at 'contents[0].parts[0]'"}}` and Stub #2 returns `200` valid audio — asserts client automatically retries once, Request #1 included `speechMetadata`, Request #2 omitted `speechMetadata` AND kept `parts[0].text` pure verbatim `text`, and synthesis succeeds cleanly!
   - Part C: Confirms non-schema HTTP `400` (e.g. `"API key not valid"`) does NOT trigger a retry and throws `SpeechSynthesisError.requestFailed(400, ...)`.
5. `speechAudioCacheInvalidatesLegacyGeminiKeyWhilePreservingOtherEngines`:
   - Verifies `SpeechAudioCache.cacheKey(engine: .gemini, ...)` is a deterministic 64-char SHA-256 hex string that differs from the legacy unversioned `"gemini"` hash (proving pre-R90 dirty Gemini cached WAV files are bypassed automatically).
   - Verifies `.openAI` and `.xaiGrok` cache keys remain identical to their pre-R90 format (zero unnecessary cache churn for non-Gemini engines).

---

## 4. Two-Batch Execution Plan + Headless Visual Aesthetic Gate (Hydrogen High)

Execute in **2 clean TDD batches** (do NOT skip tests or weaken assertions; stop immediately and report if any compile/test failure repeats twice):

### Batch 1 — Core Layout Engine, Clean Gemini TTS + Cache v2, and All TDD Checks
1. Write/update all TDD checks in `Sources/NativeSpeakerCoreChecks/main.swift` first.
2. Implement Core layer:
   - New `Sources/NativeSpeakerCore/WorkspaceLayout.swift`
   - `Sources/NativeSpeakerCore/SpeechSynthesisClient.swift`
   - `Sources/NativeSpeakerCore/SpeechAudioCache.swift`
3. Run `swift build`, `swift run NativeSpeakerCoreChecks`, `swift run NativeSpeakerExplainQualityChecks`, `swift run NativeSpeakerSmokeTests` and confirm 100% green before starting Batch 2.

### Batch 2 — Collapsible Workspace UI, Merged `Layout` Menu, Shortcuts/`Esc`, `720pt` Half-Screen, Headless Visual Aesthetic Gate, Docs, Packaging & Git Closure
1. Update `Sources/NativeSpeakerApp/LayoutPreset.swift`, `Sources/NativeSpeakerApp/NativeSpeakerReaderApp.swift`, `Sources/NativeSpeakerApp/ContentView.swift`, `Sources/NativeSpeakerApp/RootView.swift`, and `Sources/NativeSpeakerApp/ReaderViewModel.swift`.
2. **Mandatory Headless Visual Aesthetic Gate**:
   - Render offscreen PNG snapshots of the real workspace (`ContentView` hosted with a realistic seeded demo document + saved explanation + favorites using isolated temp `FileStore` + `InMemoryKeychainStore` + isolated `UserDefaults` — **ZERO real Keychain, live network, or production Application Support access!**) to `/tmp/nsr-r90-*.png` across **Light & Dark appearances** and **5 key layout states**:
     1. **`1320×840` — 3-Column Standard** (Light & Dark): verify clean toolbar alignment (`[sidebar.left]` + `[Bookshelf]` on left, `[Layout]` + `[Paste Text]` + `[Import]` + `[Settings]` + `[sidebar.right]` on right, ZERO `Focus` menu) and balanced proportions.
     2. **`1320×840` — Reader + Explain (Library Collapsed)** (Light & Dark): verify zero residual sidebar bar on the left, `sidebar.left` visually reflects collapsed state, Reader cleanly absorbs freed space with centered typography, and Explain stays steady.
     3. **`1320×840` — Pure Reader (Both Collapsed)** (Light & Dark): verify calm, book-like pure reading canvas with zero sidebars and zero stray dividers.
     4. **`720×760` — MacBook Half-Screen Reader + Explain (Library Collapsed)** (Light): verify zero clipping, zero horizontal overflow, clean toolbar fit, and readable two-column balance.
     5. **`720×760` — MacBook Half-Screen 3-Column Stress Test** (Dark): verify graceful floor scaling with zero horizontal overflow or overlapping controls.
   - Visually inspect EVERY rendered PNG with `read_file` against the Frontend Craft Guardrails (toolbar calmness, icon tint contrast in Light & Dark, alignment, zero clipping/overflow at `720pt`, centered reading rhythm), fix any visual flaw before packaging, then `rm -f /tmp/nsr-r90-*.png`.
3. Bump `Scripts/package-macos-app.sh` to `0.47.0` build `47`.
4. Update `STATE.md`, `Docs/maintenance-log.md`, `README.md`, `Docs/manual-app-smoke-test.md`, `Docs/friend-beta-test-guide.md`, `Docs/friend-beta-handoff-message.md`, and `Docs/technical-tester-quickstart.md` (verify ZERO hardcoded user home directory paths in tracked docs!).
5. Run full verification, commit, tag `r90-pure-reading-clean-voice`, push, and rebuild desktop `.app`:

```sh
swift build
swift run NativeSpeakerCoreChecks
swift run NativeSpeakerExplainQualityChecks
swift run NativeSpeakerSmokeTests
Scripts/verify-round.sh --no-ai-validation
git diff --check
```

After committing & tagging `r90-pure-reading-clean-voice` and pushing `main` + tags, rebuild and verify the desktop bundle so its timestamp is strictly newer than the latest commit:

```sh
NSR_CREATE_DESKTOP_ALIAS=1 Scripts/package-macos-app.sh
xattr -cr "dist/MurMur Reader.app" 2>/dev/null || true
codesign --verify --deep --strict "dist/MurMur Reader.app"
/usr/libexec/PlistBuddy -c "Print :CFBundleShortVersionString" -c "Print :CFBundleVersion" "dist/MurMur Reader.app/Contents/Info.plist"
stat -f "%Sm %N" "dist/MurMur Reader.app"
git log -1 --format="%ci %h %s"
```

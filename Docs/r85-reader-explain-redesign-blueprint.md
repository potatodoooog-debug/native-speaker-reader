# R85 Reader & Explain Studio Redesign + Offline Native Speech — Zero-Ambiguity Implementation Blueprint

- **Round**: R85 (`r85-reader-explain-redesign`)
- **App Version Target**: `0.43.0` build `43` (updated in `Scripts/package-macos-app.sh` and `ReaderViewModel.swift` fallback)
- **Visual Temperament**: Calm Private Study (`Apple Books × Things 3` — Operate & Read precision, restrained native macOS `.ultraThinMaterial` / `.thinMaterial` only on floating layers, zero card-inside-card visual clutter).
- **Goal**:
  1. Redesign the right-hand **ExplanationPanel** into a focused **`Explain` | `History`** segmented workspace with a unified editorial study-note view (for both fresh explanations and history details), 1-click inline Favorite / Listen / Copy actions, interactive wrapping `可复用表达` phrase capsules, calm skeleton loading state, and instant History search.
  2. Add a near-selection **Floating Liquid Glass Selection Pill** (`Explain ⌘↩`, `Listen`, `Copy`) across both Text/Screenshot (`NSTextView`) and PDF (`PDFView`), appearing only after pointer release / debounce, auto-flipping to avoid top-edge clipping, falling back cleanly when out of bounds, dismissing immediately on scroll, and never stealing keyboard focus (`⌘C` continues to work natively).
  3. Overhaul the center **ReaderPane**: declutter `ReaderHeader` (tuck destructive `Delete` and `Rename...` into a `⋯` menu), add an Apple Books–style **`Aa` Typography Popover** for Text/Screenshot (System Sans / New York Serif, `14–22pt`, line spacing, centered comfortable reading column vs wide/full, and dynamic Light/Dark System / Warm Paper / Crisp tones persisted in `ReadingStateStore`), and add **PDF Header Controls** (clickable `Page X / N` jump popover, Zoom `− / Fit / +`, and conditional `Outline` TOC popover).
  4. Add zero-dependency **Offline Native English Speech** (`AVSpeechSynthesizer`) integrated seamlessly across the floating selection pill, explanation quote, `可复用表达` phrase capsules, and a lightweight `Pronunciation` section (`US / UK` accent, `0.85× / 1.0× / 1.15×` speed, `Test Voice`) in `SettingsSheet`.
- **Out of Scope (Do NOT implement in R85)**:
  - Streaming SSE AI responses, follow-up chat questions, flashcard review mode, Markdown/Anki export, or persistent inline highlights/PDF annotations (reserved for R86).
  - Changing `Library.json` (8-field schema), `History.json` schema, `KeychainStore` service (`"NativeSpeakerReader"`), `BUNDLE_ID`, or `Application Support` directory.
  - Refreshing `Docs/dashboard.html` screenshots (leave `dashboard.html` untouched until after live visual review).
  - Adding any third-party SwiftPM dependencies or external CLI/design tools.
  - Localizing English UI chrome into Chinese (keep existing English UI chrome + Chinese 5-section explanation headings).

---

## 1. Exact File Change List

### New Files
1. `Sources/NativeSpeakerCore/ReaderPreferences.swift` — `ReaderFontFamily`, `ReaderLineSpacing`, `ReaderContentWidth`, `ReaderPaperTone`, `SpeechAccent`, `SpeechRatePreset`, `ReaderPreferences`, `FloatingSelectionPlacementResult`, and `FloatingSelectionPlacement.calculate(...)`.
2. `Sources/NativeSpeakerCore/HistoryQuery.swift` — `HistoryFilterScope`, `HistoryQuery.filter(...)`, and `HistoryClipboardFormatter`.
3. `Sources/NativeSpeakerApp/SpeechService.swift` — `@MainActor` Swift-6-safe `AVSpeechSynthesizer` wrapper with smart macOS premium/enhanced English voice selection and utterance-token race guard.
4. `Sources/NativeSpeakerApp/RenameDocumentSheet.swift` — Extracted internal inline-validated `RenameDocumentSheet` shared by `BookshelfView`, `ReaderPane`, and `LibrarySidebar`.

### Modified Code Files
5. `Sources/NativeSpeakerCore/ReadingStateStore.swift` — Add `loadReaderPreferences()` and `saveReaderPreferences(_:)`.
6. `Sources/NativeSpeakerApp/BookshelfView.swift` — Remove `private struct RenameDocumentSheet` and use shared `RenameDocumentSheet`.
7. `Sources/NativeSpeakerApp/SelectableReadingTextView.swift` — Apply `ReaderPreferences` (font family/size, line spacing, centered width via dynamic `textContainerInset`, dynamic light/dark paper tone), preserve scroll & reveal highlight on style updates, emit `isFlipped`-safe selection overlay rect on mouse-up / debounce, and dismiss immediately on scroll.
8. `Sources/NativeSpeakerApp/PDFKitReadingView.swift` — Add `PDFOutlineEntry`, `PDFViewportCommand`, zoom commands (`zoomIn`/`zoomOut`/`fitWidth`/`actualSize`), `.PDFViewScaleChanged` observation, outline extraction, and `isFlipped`-safe selection overlay rect on mouse-up / debounce with scroll dismissal.
9. `Sources/NativeSpeakerApp/ReaderPane.swift` — Decluttered `ReaderHeader` (`Aa` popover for Text/Screenshot; `Page X / N` jump popover, Zoom controls, conditional `Outline` popover for PDF; `⋯` menu with `Rename...` & confirmed `Delete`), plus `FloatingSelectionPill` overlay over the document body.
10. `Sources/NativeSpeakerApp/ExplanationPanel.swift` — `Explain` | `History` segmented workspace, unified `ExplanationNoteView` (inline Favorite/Listen/Copy, editorial typography, interactive `FlowLayout` phrase capsules), calm skeleton loading state, and `History` tab with live search + scope filters.
11. `Sources/NativeSpeakerApp/ReaderViewModel.swift` — Persist `readerPreferences`, own `speechService` (auto-stop on doc/surface/selection change), publish `currentPDFPageIndex`, add `jumpToPDFPage(_:)`, and bump fallback version to `0.43.0` / `43`.
12. `Sources/NativeSpeakerApp/SettingsSheet.swift` — Add lightweight `Section("Pronunciation")` (`Accent`, `Speed`, `Test Voice`) right above `Updates` and stop test speech on dismiss.
13. `Sources/NativeSpeakerApp/LibrarySidebar.swift` — Add `Rename...` to document context menu using shared `RenameDocumentSheet` and align subtle visual cohesion.
14. `Sources/NativeSpeakerApp/ContentView.swift` — Ensure `viewModel.stopSpeech()` runs on surface switch and keep `ReaderPane` / `ExplanationPanel` wiring clean.
15. `Scripts/package-macos-app.sh` — Bump `VERSION="0.43.0"` and `BUILD_NUMBER="${NSR_BUILD_NUMBER:-43}"`.
16. `Sources/NativeSpeakerCoreChecks/main.swift` — Add 5 deterministic TDD unit tests (isolated `UserDefaults` suites & pure functions only; zero real Keychain/network/live-repo touches).

### Modified Documentation Files (Lightweight Cadence)
17. `STATE.md` — Update snapshot to R85 (`0.43.0` build `43`, tag `r85-reader-explain-redesign`) and next steps.
18. `Docs/maintenance-log.md` — Prepend concise R85 log entry.
19. `Docs/manual-app-smoke-test.md` — Add R85 manual acceptance checklist.
20. `README.md` — Briefly mention R85 studio reader/explain redesign, floating selection pill, `Aa` typography, PDF navigation/outline, and offline pronunciation; update version `0.43.0` build `43`.

---

## 2. Interface Contracts & Core Behavior

### Component 1: Core Preferences, Geometry & History Query (`NativeSpeakerCore`)

#### `Sources/NativeSpeakerCore/ReaderPreferences.swift`
All public types MUST conform to `Equatable`, `Sendable` (and `Codable`, `CaseIterable`, `Identifiable` where applicable). Include `import CoreGraphics` (or `import Foundation` + `CoreGraphics` for `CGPoint` / `CGSize` / `CGRect`):

```swift
import CoreGraphics
import Foundation

public enum ReaderFontFamily: String, CaseIterable, Identifiable, Codable, Sendable {
    case sans
    case serif

    public var id: String { rawValue }
    public var title: String {
        switch self {
        case .sans: "Sans"
        case .serif: "Serif"
        }
    }
}

public enum ReaderLineSpacing: String, CaseIterable, Identifiable, Codable, Sendable {
    case compact
    case comfortable
    case relaxed

    public var id: String { rawValue }
    public var title: String {
        switch self {
        case .compact: "Compact"
        case .comfortable: "Balanced"
        case .relaxed: "Relaxed"
        }
    }
    public var points: Double {
        switch self {
        case .compact: 4
        case .comfortable: 7
        case .relaxed: 11
        }
    }
}

public enum ReaderContentWidth: String, CaseIterable, Identifiable, Codable, Sendable {
    case comfortable
    case wide
    case full

    public var id: String { rawValue }
    public var title: String {
        switch self {
        case .comfortable: "Focused"
        case .wide: "Wide"
        case .full: "Full"
        }
    }
    public var maxLineWidth: Double? {
        switch self {
        case .comfortable: 680
        case .wide: 860
        case .full: nil
        }
    }
}

public enum ReaderPaperTone: String, CaseIterable, Identifiable, Codable, Sendable {
    case system
    case warmPaper
    case crisp

    public var id: String { rawValue }
    public var title: String {
        switch self {
        case .system: "System"
        case .warmPaper: "Warm Paper"
        case .crisp: "Crisp"
        }
    }
}

public enum SpeechAccent: String, CaseIterable, Identifiable, Codable, Sendable {
    case us
    case uk

    public var id: String { rawValue }
    public var title: String {
        switch self {
        case .us: "US English"
        case .uk: "UK English"
        }
    }
    public var languageCode: String {
        switch self {
        case .us: "en-US"
        case .uk: "en-GB"
        }
    }
}

public enum SpeechRatePreset: String, CaseIterable, Identifiable, Codable, Sendable {
    case slow
    case normal
    case brisk

    public var id: String { rawValue }
    public var title: String {
        switch self {
        case .slow: "0.85×"
        case .normal: "1.0×"
        case .brisk: "1.15×"
        }
    }
    public var avSpeechRate: Float {
        switch self {
        case .slow: 0.42
        case .normal: 0.50
        case .brisk: 0.56
        }
    }
}

public struct ReaderPreferences: Codable, Equatable, Sendable {
    public static let minFontSize: Double = 14
    public static let maxFontSize: Double = 22

    public var fontFamily: ReaderFontFamily
    public var fontSize: Double
    public var lineSpacing: ReaderLineSpacing
    public var contentWidth: ReaderContentWidth
    public var paperTone: ReaderPaperTone
    public var speechAccent: SpeechAccent
    public var speechRate: SpeechRatePreset

    public init(
        fontFamily: ReaderFontFamily = .sans,
        fontSize: Double = 16,
        lineSpacing: ReaderLineSpacing = .comfortable,
        contentWidth: ReaderContentWidth = .comfortable,
        paperTone: ReaderPaperTone = .system,
        speechAccent: SpeechAccent = .us,
        speechRate: SpeechRatePreset = .normal
    ) {
        self.fontFamily = fontFamily
        self.fontSize = Self.clampFontSize(fontSize)
        self.lineSpacing = lineSpacing
        self.contentWidth = contentWidth
        self.paperTone = paperTone
        self.speechAccent = speechAccent
        self.speechRate = speechRate
    }

    public static let `default` = ReaderPreferences()

    public static func clampFontSize(_ value: Double) -> Double {
        min(max(value.rounded(), minFontSize), maxFontSize)
    }

    public var clampedFontSize: Double {
        Self.clampFontSize(fontSize)
    }

    public var normalized: ReaderPreferences {
        var copy = self
        copy.fontSize = Self.clampFontSize(copy.fontSize)
        return copy
    }
}
```

- **Custom `init(from decoder:)` on `ReaderPreferences`**: decode every property with `decodeIfPresent` defaulting to `.default` values and clamp `fontSize` via `Self.clampFontSize`, so future/partial JSON never breaks decoding.

- **Pure Geometry Helper (`FloatingSelectionPlacement`)**:
  ```swift
  public struct FloatingSelectionPlacementResult: Equatable, Sendable {
      public var center: CGPoint
      public var placedAboveSelection: Bool
      public var usedFallback: Bool

      public init(center: CGPoint, placedAboveSelection: Bool, usedFallback: Bool) {
          self.center = center
          self.placedAboveSelection = placedAboveSelection
          self.usedFallback = usedFallback
      }
  }

  public enum FloatingSelectionPlacement {
      public static func calculate(
          selectionRect: CGRect?,
          containerSize: CGSize,
          pillSize: CGSize,
          margin: CGFloat = 12,
          verticalGap: CGFloat = 10,
          fallbackBottomInset: CGFloat = 20
      ) -> FloatingSelectionPlacementResult
  }
  ```
  - **Exact placement rules**:
    1. Compute horizontal clamp bounds:
       - `let minX = margin + pillSize.width / 2`
       - `let maxX = max(minX, containerSize.width - margin - pillSize.width / 2)`
       - `let fallbackCenter = CGPoint(x: containerSize.width / 2, y: max(margin + pillSize.height / 2, containerSize.height - fallbackBottomInset - pillSize.height / 2))`
    2. Validate `selectionRect`: if `selectionRect == nil`, or `rect.isNull`, or `rect.isEmpty`, or `!rect.intersects(CGRect(origin: .zero, size: containerSize))`, return `FloatingSelectionPlacementResult(center: fallbackCenter, placedAboveSelection: false, usedFallback: true)`.
    3. Compute `clampedX = min(max(rect.midX, minX), maxX)`.
    4. Compute `aboveY = rect.minY - verticalGap - pillSize.height / 2`:
       - If `aboveY >= margin + pillSize.height / 2` and `aboveY <= containerSize.height - margin - pillSize.height / 2`:
         return `FloatingSelectionPlacementResult(center: CGPoint(x: clampedX, y: aboveY), placedAboveSelection: true, usedFallback: false)`.
    5. Otherwise compute `belowY = rect.maxY + verticalGap + pillSize.height / 2`:
       - If `belowY <= containerSize.height - margin - pillSize.height / 2` and `belowY >= margin + pillSize.height / 2`:
         return `FloatingSelectionPlacementResult(center: CGPoint(x: clampedX, y: belowY), placedAboveSelection: false, usedFallback: false)`.
    6. Otherwise (e.g., tall multi-paragraph selection touching both top and bottom of viewport):
       return `FloatingSelectionPlacementResult(center: fallbackCenter, placedAboveSelection: false, usedFallback: true)`.

#### `Sources/NativeSpeakerCore/HistoryQuery.swift`
```swift
import Foundation

public enum HistoryFilterScope: String, CaseIterable, Identifiable, Sendable {
    case all
    case favorites

    public var id: String { rawValue }
    public var title: String {
        switch self {
        case .all: "All"
        case .favorites: "Favorites"
        }
    }
}

public enum HistoryQuery {
    public static func filter(
        _ items: [LookupHistoryItem],
        scope: HistoryFilterScope = .all,
        documentID: UUID? = nil,
        searchQuery: String = ""
    ) -> [LookupHistoryItem]
}

public enum HistoryClipboardFormatter {
    public static func format(selectedText: String, result: ExplanationResult) -> String
    public static func format(item: LookupHistoryItem) -> String
}
```
- `HistoryQuery.filter` rules:
  1. If `scope == .favorites`, keep only `item.isFavorite`.
  2. If `let documentID`, keep only `item.documentID == documentID`.
  3. Trim `searchQuery` (`whitespacesAndNewlines`). If non-empty, keep items where ANY of `selectedText`, `explanationSummary`, `grammarNotes`, `usageScenarios`, `keyPhrases`, `naturalExpressionNotes` matches via `.localizedCaseInsensitiveContains(trimmedQuery)`.
- `HistoryClipboardFormatter.format` rules:
  - Builds clean study-note text separated by blank lines (`"\n\n"`), omitting any section whose trimmed text is empty:
    - Quote header: `"> \(trimmedSelectedText)"` (if non-empty)
    - `"中文精讲\n\(explanation)"`
    - `"语法解析\n\(grammar)"`
    - `"场景与语气\n\(bulletLines)"` (each non-empty line prefixed with `"- "`)
    - `"可复用表达\n\(bulletLines)"` (each non-empty line prefixed with `"- "`)
    - `"自然表达提示\n\(notes)"`

#### `Sources/NativeSpeakerCore/ReadingStateStore.swift`
- Add key `private static let readerPreferencesKey = "NativeSpeakerReader.readerPreferences"`.
- Add:
  - `public func loadReaderPreferences() -> ReaderPreferences` (decodes JSON, returns `.normalized`, falls back to `.default`)
  - `public func saveReaderPreferences(_ preferences: ReaderPreferences)` (encodes `preferences.normalized` to `UserDefaults`)

---

### Component 2: Offline Native Speech & Shared Rename Sheet (`NativeSpeakerApp`)

#### `Sources/NativeSpeakerApp/SpeechService.swift`
- `import AVFoundation` + `import Foundation`.
- `@MainActor final class SpeechService: NSObject, ObservableObject, AVSpeechSynthesizerDelegate`:
  - `@Published private(set) var activeSpeechID: String?`
  - `@Published private(set) var isSpeaking = false`
  - `private let synthesizer = AVSpeechSynthesizer()`
  - `private var activeUtteranceToken: ObjectIdentifier?`
  - Set `synthesizer.delegate = self` in `override init()`.
  - `func toggleSpeak(text: String, id: String, accent: SpeechAccent, rate: SpeechRatePreset)`:
    1. Trim `text` (`whitespacesAndNewlines`). If empty, call `stop()` and return.
    2. If `isSpeaking && activeSpeechID == id`, call `stop()` and return.
    3. Build `AVSpeechUtterance(string: trimmed)`, assign `utterance.voice = Self.bestVoice(for: accent)`, `utterance.rate = rate.avSpeechRate`.
    4. **Race-safe ordering (CRITICAL)**: assign `activeUtteranceToken = ObjectIdentifier(utterance)`, `activeSpeechID = id`, `isSpeaking = true` **BEFORE** calling `synthesizer.stopSpeaking(at: .immediate)` and `synthesizer.speak(utterance)`! This guarantees a late `didCancel` from the previous utterance never clears the new utterance's active state.
  - `func stop()`:
    - Clear `activeUtteranceToken = nil`, `activeSpeechID = nil`, `isSpeaking = false`, then call `if synthesizer.isSpeaking { synthesizer.stopSpeaking(at: .immediate) }`.
  - **Swift 6 strict-concurrency delegate methods**:
    - Extract `let token = ObjectIdentifier(utterance)` (which is `Sendable`) inside `nonisolated func speechSynthesizer(_:didFinish:)` and `nonisolated func speechSynthesizer(_:didCancel:)` **before** entering `Task { @MainActor [weak self] in self?.handleUtteranceEnded(token: token) }`.
    - `private func handleUtteranceEnded(token: ObjectIdentifier)`: only clear `activeUtteranceToken`, `activeSpeechID`, `isSpeaking` if `activeUtteranceToken == token`.
  - **Smart voice picker**:
    ```swift
    static func bestVoice(for accent: SpeechAccent) -> AVSpeechSynthesisVoice? {
        let target = accent.languageCode.lowercased()
        let matching = AVSpeechSynthesisVoice.speechVoices().filter {
            $0.language.lowercased() == target
        }
        if let best = matching.max(by: { $0.quality.rawValue < $1.quality.rawValue }) {
            return best
        }
        return AVSpeechSynthesisVoice(language: accent.languageCode)
    }
    ```

#### `Sources/NativeSpeakerApp/RenameDocumentSheet.swift` & `BookshelfView.swift`
- Extract `RenameDocumentSheet` from `BookshelfView.swift` into its own internal file `Sources/NativeSpeakerApp/RenameDocumentSheet.swift` (exact same inline validation & focus behavior).
- Remove the private duplicate from `BookshelfView.swift`.

---

### Component 3: Center Reader Overhaul & Floating Selection Pill (`NativeSpeakerApp`)

#### Shared macOS Helper (`overlayRectInTopLeftCoordinates` & Clipboard)
- Inside `ReaderPane.swift` (or small internal extension):
  ```swift
  #if os(macOS)
  func overlayRectInTopLeftCoordinates(from rectInView: NSRect, in view: NSView) -> CGRect? {
      guard !rectInView.isNull, !rectInView.isEmpty, rectInView.intersects(view.bounds) else {
          return nil
      }
      let clipped = rectInView.intersection(view.bounds)
      let topY = view.isFlipped ? clipped.minY : (view.bounds.height - clipped.maxY)
      return CGRect(x: clipped.minX, y: topY, width: clipped.width, height: clipped.height)
  }
  #endif
  ```
- Clipboard helper `AppClipboard.copy(_ text: String)` wrapping `#if os(macOS) NSPasteboard.general ... #elseif os(iOS) UIPasteboard.general ... #endif`.

#### `Sources/NativeSpeakerApp/SelectableReadingTextView.swift`
- Add parameters (with safe defaults so any existing call sites keep compiling cleanly):
  - `preferences: ReaderPreferences = .default`
  - `onSelectionOverlayRectChange: (CGRect?) -> Void = { _ in }`
- **Typography, Centered Reading Width & Dynamic Paper Tone (macOS)**:
  - Keep `NSScrollView` full width so the macOS scrollbar stays cleanly at the right edge of the pane.
  - Set `scrollView.drawsBackground = true`, `scrollView.backgroundColor = paperNSColor`, `textView.backgroundColor = paperNSColor`.
  - Dynamic light/dark `NSColor(name: nil) { appearance in ... }`:
    - `.system`: `.textBackgroundColor`
    - `.warmPaper`: dark (`appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua`) → `NSColor(srgbRed: 0.137, green: 0.125, blue: 0.110, alpha: 1.0)` (`#23201C`); light → `NSColor(srgbRed: 0.980, green: 0.965, blue: 0.933, alpha: 1.0)` (`#FAF6EE`).
    - `.crisp`: dark → `NSColor(srgbRed: 0.094, green: 0.094, blue: 0.102, alpha: 1.0)`; light → `NSColor(srgbRed: 1.0, green: 1.0, blue: 1.0, alpha: 1.0)`.
  - Font construction:
    - `.sans`: `NSFont.systemFont(ofSize: CGFloat(preferences.clampedFontSize), weight: .regular)`
    - `.serif`: `NSFont.systemFont(ofSize: CGFloat(preferences.clampedFontSize), weight: .regular).fontDescriptor.withDesign(.serif)` → `NSFont(descriptor:size:)` with fallback to `NSFont(name: "Georgia", size:)` / system font.
  - Line spacing: `paragraphStyle.lineSpacing = CGFloat(preferences.lineSpacing.points)`, `paragraphStyle.paragraphSpacing = CGFloat(preferences.clampedFontSize * 0.85)`.
  - Centered column width:
    - Observe `NSView.frameDidChangeNotification` on `scrollView.contentView` (`postsFrameChangedNotifications = true`).
    - Compute `horizontalInset`: if `let maxWidth = preferences.contentWidth.maxLineWidth`, `max(36, floor((viewportWidth - CGFloat(maxWidth)) / 2))`; else `36`.
    - Set `textView.textContainerInset = NSSize(width: horizontalInset, height: 32)` (keeping `textContainer?.widthTracksTextView = true`).
  - **Performance & Scroll Safety**:
    - Track `lastAppliedPreferences: ReaderPreferences?` on `Coordinator`.
    - When ONLY `preferences` changed (same `documentID` and `textView.string == text`), apply `applyReaderStyle(preferences:)` + update insets WITHOUT replacing `textView.string` or resetting scroll! Re-apply active `highlightedRange` attribute if non-nil.
- **Pointer-Release Floating Overlay & Scroll Dismissal**:
  - Track `mouseUpMonitor: Any?` (`NSEvent.addLocalMonitorForEvents(matching: .leftMouseUp)`), removed in `deinit`.
  - Track `hasPendingOverlayOnMouseUp = false` and `pendingOverlayWorkItem: DispatchWorkItem?`.
  - On `textViewDidChangeSelection`:
    - If empty or oversized: cancel pending overlay, set `hasPendingOverlayOnMouseUp = false`, emit `onSelectionOverlayRectChange(nil)`.
    - If `NSEvent.pressedMouseButtons != 0`: cancel pending overlay, set `hasPendingOverlayOnMouseUp = true`, emit `onSelectionOverlayRectChange(nil)` (zero mid-drag jitter!).
    - Else (`pressedMouseButtons == 0`, e.g., double-click / triple-click / keyboard selection): debounce `0.12s` and emit `selectionOverlayRect(in: scrollView, textView: textView)`.
  - On `leftMouseUp`: if `hasPendingOverlayOnMouseUp`, reset flag and dispatch on main queue to emit `selectionOverlayRect(...)` immediately (zero artificial delay!).
  - On `scrollViewDidScroll`: cancel pending overlay, reset flag, and immediately emit `onSelectionOverlayRectChange(nil)`.
  - Compute glyph rect via `layoutManager.glyphRange(forCharacterRange:actualCharacterRange:)` → `layoutManager.boundingRect(forGlyphRange:in:)` + `textView.textContainerOrigin` → `scrollView.convert(_:from: textView)` → `overlayRectInTopLeftCoordinates(from:in: scrollView)`.

#### `Sources/NativeSpeakerApp/PDFKitReadingView.swift`
- Add value types:
  ```swift
  struct PDFOutlineEntry: Identifiable, Equatable, Sendable {
      let id: String
      let title: String
      let pageIndex: Int
      let depth: Int
  }

  struct PDFViewportCommand: Equatable, Sendable {
      enum Kind: Equatable, Sendable {
          case zoomIn
          case zoomOut
          case fitWidth
          case actualSize
      }
      let id: UUID
      let kind: Kind
      init(id: UUID = UUID(), kind: Kind) {
          self.id = id
          self.kind = kind
      }
  }
  ```
- Add inputs/callbacks (with defaults):
  - `viewportCommand: PDFViewportCommand? = nil`
  - `onOutlineResolved: ([PDFOutlineEntry]) -> Void = { _ in }`
  - `onZoomStateChange: (CGFloat, Bool) -> Void = { _, _ in }`
  - `onSelectionOverlayRectChange: (CGRect?) -> Void = { _ in }`
- Extract outline on `PDFDocument` load (walk `document.outlineRoot`, max depth `3`, max `500` entries, resolving page via `outline.destination?.page ?? (outline.action as? PDFActionGoTo)?.destination.page`). Always call `onOutlineResolved(entries)` (including `[]` if PDF has no outline).
- Observe `.PDFViewScaleChanged` so pinch-to-zoom updates `onZoomStateChange(pdfView.scaleFactor, pdfView.autoScales)`.
- Handle `viewportCommand` (guarded by `lastHandledViewportCommandID`):
  - `.zoomIn`: `pdfView.autoScales = false; pdfView.scaleFactor = min(max(pdfView.scaleFactor, 0.25) * 1.15, 4.0)`
  - `.zoomOut`: `pdfView.autoScales = false; pdfView.scaleFactor = max(pdfView.scaleFactor / 1.15, 0.5)`
  - `.fitWidth`: `pdfView.autoScales = true`
  - `.actualSize`: `pdfView.autoScales = false; pdfView.scaleFactor = 1.0`
  - Emit `onZoomStateChange(pdfView.scaleFactor, pdfView.autoScales)`.
- Selection overlay rect (macOS):
  - Same mouse-up monitor + `NSEvent.pressedMouseButtons` guard + `0.12s` debounce + immediate `nil` on `scrollPositionChanged` / `pageChanged`.
  - Compute rect from `primaryPage = selection.pages.first`: `let inPDFView = pdfView.convert(selection.bounds(for: primaryPage), from: primaryPage)` → `overlayRectInTopLeftCoordinates(from: inPDFView, in: pdfView)` (if `nil` while valid selection exists, emit `.null` so `FloatingSelectionPlacement` uses clean bottom-center fallback!).

#### `Sources/NativeSpeakerApp/ReaderPane.swift`
- **Decluttered `ReaderHeader`** (quiet `padding(.horizontal, 16).padding(.vertical, 10)`):
  - Left: document title (`.headline`, `lineLimit(1)`) + quiet single-line caption (`Text · 1,240 words` or `PDF · 24 pages` with `.monospacedDigit()`).
  - Right controls (clean `HStack(spacing: 8)`):
    - If `viewModel.explanationFailure?.kind == .selectionTooLarge`: subtle orange pill `"Selection too large"`.
    - If `viewModel.isImporting`: small `ProgressView()`.
    - **If Text / Screenshot**: `Aa` button (`textformat.size`) opening `.popover` (`ReaderTypographyPopover`):
      - Font (`Sans` / `Serif` segmented)
      - Size (`A−` / `16 pt` `monospacedDigit()` / `A+`)
      - Spacing (`Compact` / `Balanced` / `Relaxed` segmented)
      - Width (`Focused` / `Wide` / `Full` segmented)
      - Paper (`System` / `Warm Paper` / `Crisp` swatches with subtle checkmark)
      - `Reset Defaults` link button when `viewModel.readerPreferences != .default`
    - **If PDF**:
      - Clickable **`Page X / N`** pill (`monospacedDigit()`) opening `.popover` (`PDFPageJumpPopover`: auto-focused numeric field + Enter to jump + First/Prev/Next/Last buttons).
      - Compact zoom cluster: `−` (`minus.magnifyingglass`), Fit/percentage button (`isAutoScaling ? "Fit" : "\(Int((zoomScale * 100).rounded()))%"` with `monospacedDigit()`, clicking resets to `Fit`), `+` (`plus.magnifyingglass`).
      - Conditional **`Outline`** button (`list.bullet.indent`) shown ONLY when `!pdfOutlineEntries.isEmpty`, opening `.popover` (`PDFOutlinePopover` scrolling list with `CGFloat(entry.depth * 14)` leading indent + right-aligned `p. \(entry.pageIndex + 1)` in `monospacedDigit()`).
    - **`⋯` More Menu** (`ellipsis.circle`, borderless):
      - `Rename...` (`pencil`) → opens shared `RenameDocumentSheet`
      - `Divider()`
      - `Delete Document` (`trash`, `.destructive`) → triggers existing confirmation dialog (NO naked red Delete button permanently sitting in the header!).
- **Floating Liquid Glass Selection Pill (`FloatingSelectionPill`)**:
  - Shown over `documentBody(document)` inside a `GeometryReader` when `!viewModel.selectedText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && selectionOverlayRect != nil && !viewModel.isExplaining`.
  - Position calculated by `FloatingSelectionPlacement.calculate(selectionRect: rect == .null ? nil : rect, containerSize: geo.size, pillSize: measuredPillSize)`.
  - Visual craft (respecting `accessibilityReduceMotion` & `accessibilityReduceTransparency`):
    - Outer `Capsule()` with `padding(4)`, background `.ultraThinMaterial` (or solid `Color(nsColor: .controlBackgroundColor)` when Reduce Transparency is on), `0.5pt` hairline border (`colorScheme == .dark ? Color.white.opacity(0.16) : Color.black.opacity(0.10)`), layered elevation shadow (`Color.black.opacity(0.14), radius: 12, y: 4`).
    - Inner controls (concentric `Capsule()` buttons with subtle `scaleEffect(isPressed ? 0.96 : 1.0)` press style):
      1. Primary teal button: `sparkles` + **`Explain`** + muted **`⌘↩`** keycap (or `gearshape` + **`Setup AI`** when `viewModel.aiServiceStatus.mode == .missingKey`, which triggers `onOpenSettings`). Clicking hides pill immediately and runs `viewModel.explainSelection()`.
      2. Subtle `1pt × 16pt` divider.
      3. **`🔊` Listen** icon button (`speaker.wave.2` outline / `stop.fill` filled teal when `speechService.activeSpeechID == "selection"`). Calls `viewModel.toggleSpeak(text: viewModel.selectedText, id: "selection")`.
      4. **`📋` Copy** icon button (`doc.on.doc` / `checkmark` green for 1.2s). Copies `viewModel.selectedText` via `AppClipboard.copy`.
    - Transition: when `!reduceMotion`, enter with `.opacity.combined(with: .scale(scale: 0.95)).combined(with: .offset(y: placement.placedAboveSelection ? 4 : -4))` animated `.easeOut(duration: 0.16)`, exit `.easeOut(duration: 0.11)`; when `reduceMotion`, simple `.opacity` `0.12s`.

---

### Component 4: Right-Hand `ExplanationPanel` Redesign & Wiring (`NativeSpeakerApp`)

#### `Sources/NativeSpeakerApp/ExplanationPanel.swift`
- **Panel Header (`padding(.horizontal, 16).padding(.vertical, 10)`)**:
  - Leading segmented picker (`Explain` | `History`, width ~168pt, `.segmented` style).
  - Trailing subtle AI status pill (green bolt / preview sparkle + compact provider label, tooltip shows full `aiPathDetail`).
- **Automatic Tab Sync**:
  - `.onChange(of: viewModel.isExplaining)`: if `true`, set `activeTab = .explain`.
  - `.onChange(of: viewModel.latestSavedLookup?.id)`: if non-nil, set `activeTab = .explain` and `viewModel.showCurrentExplanation()`.
  - `.onChange(of: viewModel.historyDetailItemID)`: if non-nil, set `activeTab = .explain`, sync `historyFilter = .favorites` if `historyDetailPrefersFavoritesFilter`, and call `revealHistoryItem(newValue)`.
- **`Explain` Tab (Calm Private Study Flow)**:
  - **No nested 8pt borders!** Generous `padding(.horizontal, 18).padding(.vertical, 16)`, centered `maxWidth: 760`.
  - **State 1: `viewModel.isExplaining`**:
    - Show selected English quote block (`2.5pt` teal bar + soft tint) + `ExplanationSkeletonView` (5 calm rounded placeholder blocks with `opacity 0.45 ↔ 0.85` pulse over `1.1s`; static `0.55` opacity when `reduceMotion` is true) + subtle `"Analyzing with \(viewModel.aiPathSummary)..."` caption.
  - **State 2: Active Note (`selectedHistoryItem` OR `viewModel.explanation`)**:
    - Render ONE unified `ExplanationNoteView`!
    - **Top Action Strip**:
      - Left: if viewing History Detail, compact `← Current` button + muted source caption (`PDF · Book Title · Dec 14`, orange icon if missing); if fresh explanation, quiet timestamp caption (`Saved just now` / `Dec 14, 11:05`).
      - Right (compact tactile icon buttons with `0.96` press scale):
        - **Favorite**: resolves live `LookupHistoryItem` (`selectedHistoryItem ?? liveLatestSavedLookup`), displays `star` (outline) or `star.fill` (amber/yellow) with `.symbolEffect(.bounce, value: isFavorite)` when `!reduceMotion`. Clicking calls `viewModel.toggleFavorite(item)` immediately!
        - **Listen**: `speaker.wave.2` / `stop.fill` (teal when `speechService.activeSpeechID == noteSpeechID`). Speaks the note's English quote.
        - **Copy**: `doc.on.doc` / `checkmark` (green for 1.5s). Copies `HistoryClipboardFormatter.format(...)`.
    - **Quoted English Passage**: `2.5pt` teal `Capsule` bar on left + `Color.primary.opacity(0.035)` fill (`RoundedRectangle(cornerRadius: 10, style: .continuous)`), selectable `.body` text with `lineSpacing(4)`.
    - **5 Editorial Sections** (separated by subtle `Divider().opacity(0.55)` and `18pt` spacing, clean `.subheadline.weight(.semibold)` section headers in `.secondary`, comfortable `lineSpacing(5)` Chinese copy):
      1. `中文精讲` (primary lead paragraph)
      2. `语法解析`
      3. `场景与语气` (refined bullet rows with `4.5pt` teal-tinted dots)
      4. `可复用表达` (**`PhraseCapsuleFlowLayout`** using SwiftUI `Layout` protocol, `8pt` horizontal/vertical spacing):
         - Each phrase renders as an interactive rounded capsule (`cornerRadius: 8, style: .continuous`, subtle teal-neutral fill `Color.teal.opacity(isSpeaking ? 0.14 : 0.06)` + hairline stroke when active):
           - Leading clickable area: speaker icon (`speaker.wave.2` / `stop.fill`) + phrase text (`.callout`) → calls `viewModel.toggleSpeak(text: phrase, id: phraseSpeechID)`.
           - Trailing subtle copy button (`doc.on.doc` / `checkmark`) → copies that exact phrase via `AppClipboard.copy(phrase)`.
      5. `自然表达提示`
  - **State 3: `hasSelection` (no active note yet)**:
    - Clean selection preview quote (`2.5pt` teal bar), muted context summary (`Context ready · N words`), prominent **`Explain Selection`** (`⌘↩`) button (or **`Open Settings to Explain`** when `.missingKey`) + secondary **`Listen`** button.
  - **State 4: Empty / Ready**:
    - Calm, unboxed empty state with subtle icon, short headline (`"Select English to Explain"`), and 1-line guidance (`"Highlight a word, phrase, or sentence in the reader, then click Explain or press ⌘↩."`).
  - **AI Status / Missing Key / Inline Failure**:
    - Only shown when relevant (`.missingKey`, preview demo note, or `explanationFailure != nil`), styled with soft tinted background + `0.5pt` stroke (amber for error, teal/blue for setup guidance) and `Retry` / `Open Settings` action.
- **`History` Tab**:
  - Sticky top strip (`padding(.horizontal, 16).padding(.vertical, 12)` + `Divider()`):
    - Search bar (`HStack`: `magnifyingglass`, `TextField("Search saved explanations...", text: $searchQuery)`, conditional `xmark.circle.fill` clear button) in rounded soft fill.
    - Compact filter row: `All / Favorites` segmented picker + `This Book` toggle pill (showing `monospacedDigit()` match count, only enabled when `viewModel.selectedDocument != nil`).
  - Uses `HistoryQuery.filter(viewModel.repository.history, scope: historyScope, documentID: showCurrentDocumentOnly ? viewModel.selectedDocument?.id : nil, searchQuery: searchQuery)`.
  - Clean hairline-separated `HistoryRow` list (10 items/page with `monospacedDigit()` pagination):
    - Hover background tint (`Color.primary.opacity(0.035)`), selected tint (`Color.teal.opacity(0.08)`).
    - **macOS Hover Safety**: Favorite and Delete icon buttons stay **permanently mounted** (never inside `if isHovering`); Delete adjusts opacity (`isHovering || isSelected ? 0.8 : 0.0`) so rapid clicks never lose hit targets.
    - Clicking a row calls `viewModel.openHistoryItem(item)` (which reveals source anchor in Reader AND triggers `.onChange(of: historyDetailItemID)` to switch smoothly into the `Explain` note view).
  - Filtered empty state: `"No Matching History"` with one-click `"Clear Filters"` button when search/filter is active.

#### `Sources/NativeSpeakerApp/ReaderViewModel.swift`, `SettingsSheet.swift`, `LibrarySidebar.swift`, `ContentView.swift`
- **`ReaderViewModel.swift`**:
  - Add `@Published var readerPreferences: ReaderPreferences` (loaded in `init`, saved in `didSet` to `readingStateStore`).
  - Add `let speechService = SpeechService()`.
  - Add `@Published private(set) var currentPDFPageIndex: Int = 0` (synced in `init`, `selectedDocument.didSet`, and `updatePDFPageIndex(_:for:)`).
  - Add `func jumpToPDFPage(_ pageIndex: Int)`: guards `let doc = selectedDocument, doc.kind == .pdf`, clamps `>= 0`, sets `pendingPDFPageReveal = PDFPageRevealRequest(documentID: doc.id, pageIndex: pageIndex)`, and updates `currentPDFPageIndex` + `readingStateStore`.
  - Add `func toggleSpeak(text: String, id: String)` and `func stopSpeech()`.
  - Auto-call `speechService.stop()` inside `selectedDocument.didSet`, `openBookshelf()`, `toggleBookshelf()` (when leaving reader), `clearSelection()`, and `deleteDocument(_:)` (when deleted was selected).
  - Update fallback `currentAppVersion` / `currentAppBuildNumber` to `"0.43.0"` / `"43"`.
- **`SettingsSheet.swift`**:
  - Add `Section("Pronunciation")` right above `Section("Updates")`:
    - `Picker("Accent", selection: $viewModel.readerPreferences.speechAccent)` (`.segmented`)
    - `Picker("Speed", selection: $viewModel.readerPreferences.speechRate)` (`.segmented`)
    - `Button` (`Test Voice` / `Stop Sample` reflecting `speechService.activeSpeechID == "settings-sample"`) speaking `"That phrasing carries a subtle note of irony."`.
    - Call `viewModel.stopSpeech()` inside `.onDisappear` if `"settings-sample"` is currently playing.
- **`LibrarySidebar.swift`**:
  - Add `@State private var documentPendingRename: ReadingDocument?`, add `"Rename..."` (`pencil`) to document `.contextMenu`, present `.sheet(item: $documentPendingRename)` with shared `RenameDocumentSheet`.
- **`ContentView.swift`**:
  - Pass `onOpenSettings: { showingSettings = true }` into `ReaderPane` (so the floating selection pill's `Setup AI` action works when API key is missing!).
  - Ensure `viewModel.stopSpeech()` is called if `activeSurface` leaves `.reader`.

---

## 3. Mandatory TDD Test Cases (`Sources/NativeSpeakerCoreChecks/main.swift`)

Write these 5 deterministic checks FIRST (using temporary directories and isolated `UserDefaults` suites — NEVER touch real Keychain, live Application Support, or live network):

1. `readerPreferencesPersistsAndClampsFontSize`:
   - Isolated `UserDefaults` suite: verifies default `ReaderPreferences` (`sans`, `16pt`, `comfortable` spacing/width, `system` tone, `us` accent, `normal` rate), round-trip save/load of custom preferences (`serif`, `19pt`, `relaxed`, `wide`, `warmPaper`, `uk`, `brisk`), and confirms `fontSize` clamps `10.0 → 14.0` and `30.0 → 22.0`.
2. `historyQueryFiltersByScopeDocumentAndSearchText`:
   - Mix of items across two documents, some favorited, with distinct English phrases, Chinese summaries, and key phrases.
   - Verifies `.all` vs `.favorites`, `documentID` scoping, case-insensitive English search, Chinese summary search, key-phrase search, and empty/whitespace query returning all scoped items.
3. `historyClipboardFormatterProducesCleanReadableNote`:
   - Verifies `HistoryClipboardFormatter.format(selectedText:result:)` and `format(item:)` include the quote and all non-empty Chinese sections with bullet prefixes for scenarios & key phrases, and omit empty optional sections cleanly without extra blank gaps.
4. `floatingSelectionPlacementHandlesAboveFlipFallbackAndClamping`:
   - Tests all 5 geometry scenarios in a `900×700` container with `220×38` pill:
     - Normal mid-screen selection → `placedAboveSelection == true`, `usedFallback == false`.
     - Selection near top edge (`y: 12`) → flips below (`placedAboveSelection == false`, `usedFallback == false`).
     - Tall selection spanning almost full height (`y: 10, height: 680`) → bottom-center fallback (`usedFallback == true`).
     - Selection near left edge (`x: 8`) and right edge (`x: 880`) → horizontal `center.x` strictly clamped inside `[12 + 110, 900 - 12 - 110]`.
     - `nil` or off-screen rect (`y: -200`) → bottom-center fallback (`usedFallback == true`).
5. `libraryAndHistorySchemasRemainUnchangedAfterR85Preferences`:
   - Round-trips a `ReadingDocument` and `LookupHistoryItem` in a temporary `LocalReadingRepository` alongside `ReaderPreferences` in isolated `UserDefaults`, confirming `Library.json` remains strictly the 8-field schema and preferences live strictly in `UserDefaults`.

---

## 4. Two-Batch Execution Plan (Hydrogen High)

Execute in **2 clean TDD batches** (do NOT skip tests or weaken assertions; stop immediately if the same compile/test failure repeats twice):

### Batch 1 — Core Models, TDD Tests, Speech, Reader Overhaul & Floating Pill
1. Add the 5 TDD tests in `Sources/NativeSpeakerCoreChecks/main.swift` first.
2. Implement `ReaderPreferences.swift`, `HistoryQuery.swift`, `ReadingStateStore.swift`.
3. Implement `SpeechService.swift`, `RenameDocumentSheet.swift`, and deduplicate `RenameDocumentSheet` in `BookshelfView.swift`.
4. Implement `SelectableReadingTextView.swift`, `PDFKitReadingView.swift`, `ReaderPane.swift`, `SettingsSheet.swift`, `LibrarySidebar.swift` (plus any minimal `ReaderViewModel` properties needed to compile Batch 1 cleanly).
5. Run `swift build`, `swift run NativeSpeakerCoreChecks`, `swift run NativeSpeakerSmokeTests` and confirm all green before moving to Batch 2.

### Batch 2 — Explain Panel Redesign, Full Wiring, Version Bump, Docs & Git Closure
1. Redesign `ExplanationPanel.swift` (`Explain | History` segmented workspace, unified `ExplanationNoteView`, interactive `PhraseCapsuleFlowLayout`, skeleton loading, live History search).
2. Complete `ReaderViewModel.swift` and `ContentView.swift` wiring (speech auto-stop, `currentPDFPageIndex`, `jumpToPDFPage`, floating pill `onOpenSettings`).
3. Bump `Scripts/package-macos-app.sh` to `0.43.0` build `43`.
4. Update `STATE.md`, `Docs/maintenance-log.md`, `Docs/manual-app-smoke-test.md`, `README.md` (zero `/Users/` paths in tracked docs!).
5. Run full verification, commit, tag `r85-reader-explain-redesign`, push, and rebuild desktop `.app`:

```sh
swift build
swift run NativeSpeakerCoreChecks
swift run NativeSpeakerExplainQualityChecks
swift run NativeSpeakerSmokeTests
Scripts/verify-round.sh --no-ai-validation
git grep -n '/Users/' -- '*.md' 'Docs/*.html' ':!Docs/r82-trust-safety-blueprint.md' ':!Docs/r83-sidebar-pdf-updater-blueprint.md' ':!Docs/r84-dedicated-bookshelf-blueprint.md' || true
```

After committing & tagging `r85-reader-explain-redesign` and pushing with `GIT_TERMINAL_PROMPT=0 git push origin main --tags`, rebuild and verify the desktop bundle so its timestamp is strictly newer than the latest commit:

```sh
NSR_CREATE_DESKTOP_ALIAS=1 Scripts/package-macos-app.sh
xattr -cr "dist/MurMur Reader.app" 2>/dev/null || true
codesign --verify --deep --strict "dist/MurMur Reader.app"
/usr/libexec/PlistBuddy -c "Print :CFBundleShortVersionString" -c "Print :CFBundleVersion" "dist/MurMur Reader.app/Contents/Info.plist"
stat -f "%Sm %N" "dist/MurMur Reader.app"
git log -1 --format="%ci %h %s"
```

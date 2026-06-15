# R62 Source Anchor Design Note

Date: 2026-06-15

Purpose: decide whether Favorites and History should store enough source-location data to return readers from a saved explanation back to the original passage.

This is a design note only. R62 does not change the data model, repository JSON, reader UI, PDF handling, or History navigation behavior.

## Current Behavior

- History records store `documentID`, `selectedText`, `surroundingContext`, `documentKind`, explanation fields, favorite state, and creation date.
- Sidebar Favorites can open the saved explanation and switch back to the source document when it still exists.
- Favorites and History do not jump to an exact text range, PDF page, or screenshot coordinate.
- PDF reading memory stores only the last visible page per document in `ReadingStateStore`.
- Text selections currently know their `NSRange` inside `SelectableReadingTextView`, but that range is not passed into `LookupRequest` or saved in History.
- PDF selections currently pass only the selected string out of `PDFKitReadingView`; the page is saved as reading progress, not as per-history source data.

## Recommendation

Proceed to implementation, but only as a phased source-anchor feature.

The next implementation round should start with Text anchors because they are local, deterministic, and closest to the existing text selection path. PDF anchors should come after the Text path proves the data model and UI flow. Screenshot/OCR coordinates should remain deferred.

## Proposed Anchor Shape

The future History model can add an optional anchor field:

```swift
var sourceAnchor: SourceAnchor?
```

Suggested payload:

```swift
struct SourceAnchor: Codable, Equatable, Sendable {
    var kind: SourceAnchorKind
    var textRange: TextSourceRange?
    var pdfPage: PDFSourcePage?
    var selectedTextFingerprint: String?
}

enum SourceAnchorKind: String, Codable, Sendable {
    case textRange
    case pdfPageSearch
}

struct TextSourceRange: Codable, Equatable, Sendable {
    var location: Int
    var length: Int
}

struct PDFSourcePage: Codable, Equatable, Sendable {
    var pageIndex: Int
}
```

Keep the field optional so old History JSON decodes as `nil`. Keep Text and PDF subpayloads optional so future phases do not require another migration.

`selectedTextFingerprint` should be a short non-secret stability aid, not a new search engine. It can be derived from normalized selected text and used to avoid jumping when the document changed enough that the saved range no longer matches.

## Phase 1: Text Range

Goal: clicking a Text favorite or History item can return to the source document, scroll to the saved range, and temporarily highlight it.

Implementation direction:

- Extend the text selection callback to pass `selectedText`, `surroundingContext`, and `NSRange`.
- Store a Text source anchor on new lookup records only.
- On open from Favorite or History, switch to the source document first, then request the Reader to reveal the saved range.
- Validate before jumping: `location >= 0`, `length > 0`, range is inside the current document text, and the current substring still matches the saved selected text after simple normalization.
- If validation fails, fall back to the current R60 behavior: open the saved explanation and show source summary, without claiming exact return.

User-facing behavior:

- This should feel like "show me where I found this" rather than a permanent selection restore.
- The highlight should be temporary so the app does not imply an old selection is currently active in Explain.
- Existing History items without anchors should continue to open exactly as they do now.

## Phase 2: PDF Page + Best-Effort Search

Goal: for new PDF history records, return to the most likely page and optionally locate the selected text on or near that page.

Implementation direction:

- Capture `pageIndex` from the `PDFSelection` pages in `PDFKitReadingView`, not from the document's last reading progress alone.
- Store `pdfPage.pageIndex` on new lookup records.
- When opening a saved PDF item, navigate to that page first.
- Then attempt a best-effort text search with the raw or cleaned selected text.
- If search fails, stay on the saved page and keep the saved explanation open.

Risk notes:

- PDFKit selection text can contain text-layer artifacts that the cleanup layer repairs before History sees it.
- A cleaned selection may not exactly match the raw PDF text layer.
- Multi-page selections and OCR-fallback PDFs should be treated conservatively.

This phase should not promise exact bounding-box highlight until the app stores reliable PDF selection geometry.

## Deferred: Screenshot/OCR Coordinates

Do not implement precise screenshot coordinates yet.

Current image imports become cleaned text documents after Vision OCR. The app does not store OCR bounding boxes, source image layout, or coordinate transforms. Adding precise image anchors would require new OCR payload storage, image display behavior, and privacy-sensitive visual verification.

For now, screenshot/image history can use the same Text anchor path after import because the reader displays OCR text as text.

## Architecture Impact

Low to moderate if phased.

- The repository can keep the same local JSON snapshot architecture.
- Adding an optional Codable field to `LookupHistoryItem` is compatible with old records if decoding supplies `nil`.
- `LookupRequest` can either gain optional anchor metadata or the repository can accept anchor metadata beside the request when recording a lookup.
- Reader reveal should be view-model state, not direct coupling between `ExplanationPanel` and the underlying AppKit/PDFKit views.

Avoid a broad source-location abstraction until Text and PDF have both produced real implementation friction. A small optional anchor payload is enough for the next round.

## Maintenance Cost

- Text range: low. It uses the current text view selection range and simple substring validation.
- PDF page/search: medium. It needs page-aware callbacks and search fallback rules.
- Screenshot/OCR coordinates: high. It needs stored OCR geometry and image-coordinate verification.

The main maintenance risk is over-promising precision. The UI should describe missing or failed anchors plainly and keep the current saved-explanation review path intact.

## Old History Compatibility

Old History items must remain valid.

- `sourceAnchor == nil` means the item has no exact source return data.
- Missing source documents still show the existing missing-source hint.
- Records whose document still exists but lack anchors should keep the current behavior: switch source document when possible and open History Detail.
- No backfill is required for old History. Backfilling by selected text search would be tempting but could jump to the wrong repeated phrase.

## Verification Plan

For the Text implementation round:

- CoreChecks: new `SourceAnchor` Codable round trip.
- CoreChecks: legacy History JSON without `sourceAnchor` decodes with `nil`.
- CoreChecks: recording a lookup with a text range persists and reloads the anchor.
- CoreChecks: invalid ranges are rejected by a small anchor validation helper.
- Manual app check: create a Text explanation, favorite it, click the favorite, confirm the source document opens, the passage is revealed, and a temporary highlight appears.
- Manual app check: old favorite without anchor still opens History Detail without jump wording.

For the PDF implementation round:

- CoreChecks for page anchor persistence.
- Optional `NativeSpeakerPDFRegression` extension only when using local real PDF samples.
- Manual app check for page navigation and best-effort search fallback.

## Decision

Worth entering implementation.

Recommended next round: implement Phase 1 Text range anchors with old-History compatibility and focused checks. Keep PDF page/search and OCR coordinates out of that implementation round.

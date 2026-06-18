# MurMur Reader State

Last updated: 2026-06-17

## Current Snapshot

- Latest round: R81 Technical Tester Quickstart.
- Latest tag target: `r81-technical-tester-quickstart`.
- Previous round: R80 Friend Beta Package Prep.
- Previous tag: `r80-friend-beta-package-prep`.
- App display name: `MurMur Reader`.
- Internal package/product, bundle id, Keychain service, UserDefaults keys, and Application Support directory still use `NativeSpeakerReader`.
- Current double-click app path: `/Users/elriclee/Documents/native-speaker-reader/dist/MurMur Reader.app`.
- Current Desktop launcher: `~/Desktop/MurMur Reader`.
- Current release posture: private friend beta planning, not public release.
- Current verified platform target: macOS 14+ on Apple Silicon first.
- Current local app version: `0.40.0` build `40`.
- Current friend beta package name: `MurMur Reader-0.40.0-friend-beta.1-macos-arm64.zip`.
- Current technical tester path: GitHub clone + CLI/agent quickstart in `Docs/technical-tester-quickstart.md`.

## Standard Commands

Run the fast local checks:

```sh
swift build
swift run NativeSpeakerCoreChecks
swift run NativeSpeakerSmokeTests
```

Run the standard round harness:

```sh
Scripts/verify-round.sh
```

Run the local-only round harness:

```sh
Scripts/verify-round.sh --no-ai-validation
```

Run the optional local real-PDF probe when a representative imported PDF exists:

```sh
swift run NativeSpeakerPDFRegression
```

Run the packaging round harness:

```sh
Scripts/verify-round.sh --package
```

Build the local app bundle and Desktop launcher:

```sh
NSR_CREATE_DESKTOP_ALIAS=1 Scripts/package-macos-app.sh
```

Launch the app during development:

```sh
swift run NativeSpeakerApp
```

Launch demo mode:

```sh
NSR_DEMO=1 swift run NativeSpeakerApp
```

## Current Product Notes

- PDF selection cleanup is intentionally narrow and sample-driven.
- The cleanup only runs on the PDF selection path.
- PDF selection context is located with the raw PDFKit selection before selected text and context are cleaned together.
- Standalone `a` cleanup recognizes line-level PDF artifacts before quoted first-person artifacts such as `“T’m...` after the selection cleaner repairs them to `“I’m...`, including multi-line selections.
- `NativeSpeakerPDFRegression` checks local real PDF text-layer artifacts without printing PDF text and stays outside the default harness because it depends on local user-imported samples.
- R70 local run passed against the imported Revolutionary Road sample: quoted `T said`, quoted `IT mean`, the multi-line longshoreman artifact, ordinary leading `a` negative cases, context alignment, and full-document size guard were covered. Mouse selection and `Command + A` remain manual app gates.
- R71 keeps that privacy-preserving probe but now prints page hints for the first quoted `T said`, quoted `IT mean`, and multi-line longshoreman matches so the desktop mouse-selection gate is faster to run.
- R72 real desktop app manual pass is confirmed by user testing: PDF mouse selections show `PDF Selection Ready`, known artifacts clean correctly in Selected text, Explain/Favorite/History return to the saved PDF page, `Back to Current` works, and `Command + A` / large selection shows `Selection Too Large`.
- Oversized selections are blocked before they enter Selection, Explain prompts, or History.
- Demo/sample content can use Preview explanations without an API key.
- User-imported text, screenshots, and PDFs require a live provider before Explain.
- In live-ready mode, the Explain panel uses the compact top pill for provider status and keeps the main panel focused on selection, action, explanation, and History.
- When History Detail is open in Explain Focus, the panel now behaves like a review surface: the empty selection scaffolding is hidden and the explanation content stays inside a readable-width column instead of stretching across the full window.
- History Detail now uses review-oriented typography: the saved selection is a quiet quote block, explanation sections have clearer line spacing, and reusable phrases are shown as short review lines.
- History rows show clearer scan metadata: selected rows get a `Viewing` marker, favorited rows show `Favorite`, and `History Detail` returns with `Back to Current`.
- R73 tightens the History/Favorites review area: History scope copy is shorter, current-document counts are easier to scan, and `Favorite` / `Viewing` appear as compact status badges.
- R74 real desktop app review confirmed the R73 polish looks good in Balanced, Reading Focus, and Explain Focus: scope text, badges, pagination, and narrow Explain widths are not crowded.
- R75 real desktop app and source review confirmed the button feedback, toast style, disabled Explain state, and History/Favorites visual density remain calm enough; no SwiftUI source change was needed.
- R76 long-History manual pass confirmed pagination, Page menu jump, previous/next page buttons, Current Document filtering, All/Favorites switching, left-sidebar Favorite review, `Back to Current`, and delete confirmation. The Page menu label now reads `Page X / Y` without the decorative number symbol.
- R77 real desktop app review confirmed History Detail typography feels comfortable in both Balanced and Explain Focus: the selected source quote, Chinese explanation, grammar section, scenario list, phrase list, and natural expression notes all scan well. No additional SwiftUI polish or external GitHub skill installation is needed for this surface right now.
- R78 real desktop app review confirmed Settings function and layout feel strong as-is: AI status, provider presets, safe provider summary, Check Connection, diagnostics, replacement-only API key handling, and Privacy notes remain preset-first and user-facing. No SwiftUI source change or external GitHub skill installation is needed for Settings right now.
- R79 defines the first friend beta boundary: one trusted macOS tester first, macOS 14+ Apple Silicon as the current supported target, local/ad-hoc app bundles only for now, and public distribution work deferred until Developer ID signing, notarization, release packaging, and broader compatibility are ready.
- R80 prepares the first friend beta handoff for a technical macOS tester who has their own API key: short copy/paste message, live-provider test scope, front-end interaction feedback prompts, and a local arm64 zip package. The zip stays in `dist/` and is not committed.
- R81 responds to the first tester's pre-install feedback: for technical testers, GitHub link + CLI/agent setup should be the preferred entry path, with the manual zip kept as a fallback. `Docs/technical-tester-quickstart.md` captures clone, verify, package, open, privacy rules, an agent prompt, and feedback format.
- Sidebar Favorites are clickable review entries. Clicking one opens the saved explanation in the right Explain panel, switches to the source document when available, and shows a missing-source hint when the original document is gone.
- Favorite state is covered by CoreChecks for local persistence across repository reloads, protecting the left sidebar Favorites data source.
- History Detail header actions use non-compressing labels inside a deterministic layout so `Back to Current` remains readable: actions stay side by side when full labels fit and stack in narrower Explain columns. Do not wrap these actions in `ViewThatFits`.
- R62 documents a phased source-anchor plan in `Docs/source-anchor-design-note.md`.
- New Text History/Favorite records save an optional source anchor. Opening an anchored Text item switches to the source document, scrolls to the saved range, and briefly highlights it.
- Old History records remain compatible with `sourceAnchor == nil` and keep the existing saved-explanation behavior.
- Text anchors are validated against the current document before jumping; stale or mismatched anchors fall back to saved-explanation review.
- PDF source anchors now support page-level return for new PDF History/Favorite records. Page-internal text search or exact PDF geometry remains deferred.
- Screenshot/OCR precise coordinates remain deferred because imported images currently become cleaned text without stored OCR bounding boxes.
- Reading position persists across document switches: PDF saves page index, text documents save scroll fraction (both via UserDefaults). Position restores silently on switch-back.
- PDF import deduplication uses original filename slug + file size matching. Duplicate imports switch to existing document with a status message.
- Library sidebar uses explicit onTapGesture for document selection (not SwiftUI List selection binding) due to macOS class-type identity issues.
- API keys must stay in Keychain or local environment variables. Do not write them into code, docs, screenshots, or logs.
- The project loop is the default development rhythm, not a rigid rule. Use the Exception Protocol when evidence falls outside the expected checklist.
- `AGENTS.md` is the repo entry rulebook for future agents; `LOOP.md` is the round workflow; `STATE.md` is the current handoff snapshot.
- The Product Design Gate is part of the loop for UI, UX, and workflow changes. Design quality, visual hierarchy, state feedback, discoverability, consistency, and misoperation protection are first-class checks.
- Dashboard screenshots are visual milestones, not required every round. Update them when a visible UI change is worth preserving.
- GitHub skills are treated as optional external design helpers. Record strong candidates, but install them only when a round genuinely needs extra design judgment, unfamiliar platform guidance, or repeated manual review would slow progress.
- Visual evidence is not enough when a bug depends on one character, quote mark, apostrophe style, or stray line. Convert the observed UI text into an exact string regression before calling the fix verified.
- Harness commands are the loop's verification layer. Skills are optional expert tools for specific round types.

## Completed This Session

- Text source-anchor manual app pass: all six steps verified (select, explain, favorite, sidebar jump+highlight, history detail, back to current, old history compatibility). Issue found was stale app binary predating R63 commit; repackaged and retested successfully.
- PDF source-anchor implementation: new PDF History/Favorite records save the selection page index. Clicking a PDF Favorite or History item jumps to the saved page. No page-internal text highlight (deferred). Verified with manual app pass.
- History Detail header fit pass: replaced the unreliable `ViewThatFits` action group with a small deterministic SwiftUI layout that measures the two bordered buttons and stacks them before `Back to Current` can truncate.
- History Detail truncation hotfix: screenshot evidence showed `Back to Current` still rendering as `Back to...` in Reading Focus because bordered buttons could report/compress to a shortened label width. The action labels now refuse horizontal compression before the layout decides whether to stay horizontal or stack.
- Explain Focus hierarchy pass: the Explain panel now treats open `History Detail` as a review surface, hides the empty selection scaffolding, and constrains the content width so the review column reads more calmly in wide windows.
- History Detail reading typography pass: saved selections render as quoted source excerpts, explanation sections breathe more clearly, and reusable phrases are easier to scan without changing the underlying History data.
- Favorites navigation pass: reviewed the sidebar Favorites -> History Detail -> source document path and added a CoreChecks persistence check for favorite toggles.
- Real PDF regression spot-check: `swift run NativeSpeakerPDFRegression` passed on the local imported Revolutionary Road sample, confirming the known artifact cleanup and size guard without printing PDF text.
- PDF manual gate page hints: `NativeSpeakerPDFRegression` now prints page numbers for the first known artifact matches, making the remaining desktop mouse-selection pass easier without exposing PDF text.
- PDF manual gate confirmed: user verified the real desktop App PDF selection cleanup, Favorite saved-page return, `Back to Current`, and `Selection Too Large` flows with screenshots and direct use.
- Reader / Explain review polish: History scope copy is calmer, current-document filtering is easier to understand, and History rows use compact `Favorite` / `Viewing` badges for faster scanning.
- Reader / Explain polish app check: user confirmed Balanced, Reading Focus, and Explain Focus all look good after R73; Codex also inspected a desktop screenshot and found scope copy, counts, and `Favorite` badges readable without adding visual noise.
- Button / toast / header polish check: user confirmed current button/status experience feels good; Codex inspected the desktop app and source paths for disabled Explain, History rows, Favorites, toast messages, and deterministic History Detail header layout. No extra UI chrome was added.
- History pagination label polish: user confirmed long-History pagination, Page menu, previous/next, Current Document, All/Favorites, left-sidebar Favorites, `Back to Current`, and delete confirmation. Removed the decorative number icon from the Page menu trigger so it reads more calmly.
- History Detail typography app check: user confirmed Balanced and Explain Focus both feel comfortable for saved explanation review. Codex reviewed the screenshots with the Product Design Gate and local `frontend-skill`; current typography, width, quote treatment, and list rhythm pass without code changes or external skill installation.
- Settings information hierarchy app check: user confirmed the Settings screen's function and layout now feel strong. Codex reviewed `SettingsSheet.swift` against the Product Design Gate and local `frontend-skill`: the flow remains status first, preset-first, advanced details disclosed, key handling replacement-only, and diagnostics repair-oriented without exposing secrets. No source change or external GitHub skill installation was needed.
- Friend beta readiness audit: added a private friend beta guide and recorded the release/platform boundary. Current scope is one trusted macOS 14+ Apple Silicon tester, with iOS/iPadOS as later validation and Windows out of scope. Public distribution remains deferred until signing, notarization, packaging, and support expectations are clearer.
- Friend beta package prep: prepared a short handoff message for the first technical macOS tester, expanded the guide for live provider testing and front-end/interaction critique, and produced a local zip package for manual handoff without committing the binary.
- Technical tester quickstart: added a GitHub + command-line + agent-first path for the first engineer tester. The route runs `Scripts/verify-round.sh --no-ai-validation`, packages the app, opens it locally, and keeps API keys in Settings/Keychain only.
- Library sidebar click selection: replaced broken `List(selection:)` with explicit `onTapGesture` per row. Root cause was SwiftUI's selection binding failing with class (reference type) models on macOS.
- PDF import duplicate detection: imports with matching filename slug + file size switch to existing document instead of creating duplicates. Automated test added.
- Reading position persistence: text documents save scroll fraction, PDF documents save page index. Both survive document switching reliably. Fixed Coordinator callback binding bug where `onPageChange` was permanently bound to the first loaded document.

## Next Candidate Tasks

1. Send technical tester GitHub/CLI quickstart and collect feedback.

Send the tester `Docs/technical-tester-quickstart.md` or the Chinese handoff message and validate:

- Whether clone, verification, package, and open work on another Mac.
- Whether Demo, Settings, Check Connection, real text/PDF Explain, History, Favorites, and `Back to Current` work on another Mac.
- Whether the tester sees any front-end hierarchy, density, copy, or interaction issues.
- Whether any feedback requires R82 fixes before a second tester.

2. Cross-document source-anchor review.

Create or reuse at least two saved explanations and verify:

- Favoriting a History row adds it to the left sidebar Favorites section.
- Clicking a left sidebar favorite opens `History Detail` in the right Explain panel.
- The left favorite row shows `Viewing in Explain`.
- If the favorite belongs to another document, the Library selection switches to that source document.
- Delete confirmation still names the selected text.

3. Explain Focus / Balanced hierarchy pass in the app.

Reopen the desktop app and verify the same History Detail / Reading Focus / Explain Focus flow in a wider window:

- `History Detail` should read like a review surface, not a second empty explain workspace.
- The empty selection card and disabled explain button should stay hidden while a saved history item is open.
- The long explanation body should stay inside a readable-width column in `Explain Focus`.
- `Balanced` should still feel calm and not show extra visual noise above history review.

4. Explain panel focus pass in the app.

Use the same real PDF sample or any imported text and verify:

- With a live provider saved, the right panel starts with the selection card rather than a large `API Key Saved` card.
- The compact top pill still shows the live provider path.
- After explaining a selection, the saved notice says the current explanation is shown below and saved in History.

5. Future real PDF regression spot-check.

Use the same real PDF sample in the app and verify:

- Optional preflight: `swift run NativeSpeakerPDFRegression`.
- Quoted `T said` selections become quoted `I said` selections.
- `"T'm a longshoreman."` becomes `"I'm a longshoreman."`
- `a` followed by `“T’m a longshoreman.”` should become only `“I’m a longshoreman.”` in Selected text and History.
- Multi-line selections such as `“What do you do?”` + standalone `a` + `“T’m a longshoreman.”` should remove the standalone `a` while preserving the surrounding selected lines.
- `IT mean` first-person artifact still cleans only in the high-confidence PDF selection boundary.
- A normal sentence like `No, T said yes.` is not rewritten.
- A normal leading `a` line is not removed.
- The explanation context stays near the selected paragraph, not the start of the PDF.
- Accidental `Command + A` or very large selection shows `Selection Too Large`.

6. Reader / Explain polish.

Continue with first technical tester feedback triage, release packaging, or future source-location planning after the R81 quickstart.

7. GitHub skills decision point.

If a future visual round feels harder to judge than current SwiftUI/layout work, consider enabling one external GitHub skill before editing:

- `twostraws/SwiftUI-Agent-Skill`
- `AvdLee/SwiftUI-Agent-Skill`
- `Wholiver/swiftui-design-skill`
- `twostraws/Swift-Agent-Skills`
- `vabole/apple-skills`

Treat star count as a discovery signal only. Do not install one just because it is popular; install only if the round needs broader design critique, unfamiliar Apple platform guidance, or repeated manual review would otherwise slow progress.

## Deferred

- Do not install or require external loop engineering tools yet.
- Do not add `awizemann/harness` until real macOS UX friction testing needs an external dependency.
- Do not add SnapshotTesting or ViewInspector until formal XCTest or Swift Testing targets exist.
- Do not add SwiftLint or SwiftFormat until a style gate is worth the formatting churn.
- Do not introduce TCA unless app state outgrows the current view-model/repository architecture.

## Loop Memory

`LOOP.md` is the reusable round process. `STATE.md` is the current handoff snapshot. Keep both local and GitHub-synced so future development starts with the same facts.

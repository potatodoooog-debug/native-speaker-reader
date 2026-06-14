# MurMur Reader State

Last updated: 2026-06-14

## Current Snapshot

- Latest round: R58 Agent Entry Rules and Product Design Gate.
- Latest tag target: `r58-agent-entry-design-gate`.
- Previous UI round: R57 Explain Panel Focus Polish.
- Previous UI tag: `r57-explain-panel-focus-polish`.
- App display name: `MurMur Reader`.
- Internal package/product, bundle id, Keychain service, UserDefaults keys, and Application Support directory still use `NativeSpeakerReader`.
- Current double-click app path: `/Users/elriclee/Documents/native-speaker-reader/dist/MurMur Reader.app`.
- Current Desktop launcher: `~/Desktop/MurMur Reader`.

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
- Oversized selections are blocked before they enter Selection, Explain prompts, or History.
- Demo/sample content can use Preview explanations without an API key.
- User-imported text, screenshots, and PDFs require a live provider before Explain.
- In live-ready mode, the Explain panel uses the compact top pill for provider status and keeps the main panel focused on selection, action, explanation, and History.
- API keys must stay in Keychain or local environment variables. Do not write them into code, docs, screenshots, or logs.
- The project loop is the default development rhythm, not a rigid rule. Use the Exception Protocol when evidence falls outside the expected checklist.
- `AGENTS.md` is the repo entry rulebook for future agents; `LOOP.md` is the round workflow; `STATE.md` is the current handoff snapshot.
- The Product Design Gate is part of the loop for UI, UX, and workflow changes. Design quality, visual hierarchy, state feedback, discoverability, consistency, and misoperation protection are first-class checks.
- Dashboard screenshots are visual milestones, not required every round. Update them when a visible UI change is worth preserving.
- Visual evidence is not enough when a bug depends on one character, quote mark, apostrophe style, or stray line. Convert the observed UI text into an exact string regression before calling the fix verified.
- Harness commands are the loop's verification layer. Skills are optional expert tools for specific round types.

## Next Candidate Tasks

1. Explain panel focus pass in the app.

Use the same real PDF sample or any imported text and verify:

- With a live provider saved, the right panel starts with the selection card rather than a large `API Key Saved` card.
- The compact top pill still shows the live provider path.
- After explaining a selection, the saved notice says the current explanation is shown below and saved in History.
- History still shows the new item and can open details, favorite, and delete.

2. Real PDF regression spot-check.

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

3. Reader / Explain polish.

Continue with History scanning, current item state, and button feedback if the R57 focus change feels better.

4. Settings information hierarchy polish.

Keep Settings preset-first and user-facing. Avoid turning it into a technical provider form.

## Deferred

- Do not install or require external loop engineering tools yet.
- Do not add `awizemann/harness` until real macOS UX friction testing needs an external dependency.
- Do not add SnapshotTesting or ViewInspector until formal XCTest or Swift Testing targets exist.
- Do not add SwiftLint or SwiftFormat until a style gate is worth the formatting churn.
- Do not introduce TCA unless app state outgrows the current view-model/repository architecture.

## Loop Memory

`LOOP.md` is the reusable round process. `STATE.md` is the current handoff snapshot. Keep both local and GitHub-synced so future development starts with the same facts.

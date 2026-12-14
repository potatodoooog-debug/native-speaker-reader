# MurMur Reader

A personal English reading assistant for macOS first, with iOS-ready shared SwiftUI code.

Display name: `MurMur Reader`. Internal package, storage, and Keychain identifiers still use `NativeSpeakerReader` for compatibility with existing local data.

## Current Platform Status

MurMur Reader is currently a macOS-first private beta.

- Current verified product target: macOS 14+ on Apple Silicon.
- Current local app version: `0.44.0` build `44`.
- Current distribution state: local ad-hoc signed `.app` for owner/developer testing.
- Friend beta scope: one trusted macOS tester first, using the guide in `Docs/friend-beta-test-guide.md`.
- Technical tester path: GitHub clone + CLI/agent quickstart in `Docs/technical-tester-quickstart.md`.
- Current friend beta package target: `MurMur Reader-0.40.0-friend-beta.1-macos-arm64.zip`.
- Not public-release ready yet: Developer ID signing, notarization, a DMG or zip release flow, automatic updates, Intel Mac validation, and Mac App Store distribution are still deferred.
- iOS/iPadOS: shared SwiftUI/Core code is declared for iOS 17+, but tester installation and touch-first UI validation are not ready yet.
- Windows: out of scope for the current SwiftUI/PDFKit/Vision/Keychain architecture.

## MVP

- Import pasted text, screenshots/images, and PDFs (including multi-file `Import` and drag-and-drop on Bookshelf).
- Browse your entire library in the Dedicated Bookshelf (`Command + 0` or toolbar `Bookshelf` / `Reader`), featuring async PDF page-1 and top-aligned screenshot covers, reading progress, format filters, live search, 4 sort modes, Grid/List toggle, inline-validated Rename, and direct `★ N` favorites review jumps.
- Customize Text/Screenshot reading typography in the Reader `Aa` popover (`Sans`/`Serif`, `14–22pt`, line spacing, centered reading width, and Light/Dark-adaptive `System`/`Warm Paper`/`Crisp` paper tones), and navigate PDFs with `Page X / N` jump, `− / Fit / +` zoom, and conditional `Outline` TOC popovers.
- Trigger `Explain ⌘↩`, `Listen` (offline `AVSpeechSynthesizer` with interjection anti-spelling cleanup by default, or optional expressive neural TTS via `Gemini`, `xAI Grok`, `OpenAI`, or `Custom` `/audio/speech` with `Natural`/`Storyteller`/`Coach` styles, 50 MB / 200-clip disk LRU cache, and automatic offline fallback), or `Copy` directly from the floating liquid-glass pill near your Text or PDF selection.
- Extract text locally with PDFKit and Vision OCR.
- Select words, sentences, or paragraphs in the reader.
- Send only the selection plus nearby context to OpenAI for Chinese explanations.
- Store API keys in Keychain.
- Save lookup history automatically and mark useful items as favorites, grouped cleanly under each source book in the collapsible Library sidebar.
- Review notes in the `Explain | History` segmented right panel with unified editorial study notes, speakable/copyable `可复用表达` phrase capsules, contextual Follow-up Q&A (`追问笔记`) with focus-revealed Chinese quick prompts, and instant History search (`All` / `Favorites` / `This Book`).
- Jump from newly saved text Favorites or History items back to the original passage with a temporary Reader highlight.
- Review History and Favorites comfortably across balanced, reader-focused, and explain-focused layouts after the latest desktop app polish pass.
- Switch between saved layout presets for reading-focused, balanced, review, split-screen, or custom workflows.
- Switch into temporary Reader Focus or Explain Focus workspaces.

## Project Layout

```text
Package.swift
Sources/
  NativeSpeakerCore/   Core models, local repository, Keychain, OCR, PDF, AI client
  NativeSpeakerApp/    SwiftUI app shell and views
  NativeSpeakerCoreChecks/
```

## Run and Verify

Open this folder in Xcode to launch the macOS app, or use Swift Package Manager for command-line verification:

```sh
Scripts/verify-round.sh
```

This runs the standard round harness: build, core checks, Explain quality checks, smoke tests, AI validation, Dashboard script parsing, and `git diff --check`.

The harness also runs `NativeSpeakerExplainQualityChecks`, a local Preview-based quality baseline for the Explain flow.

For a full local packaging pass:

```sh
Scripts/verify-round.sh --package
```

For a faster local-only pass that skips provider validation:

```sh
Scripts/verify-round.sh --no-ai-validation
```

Launch the macOS app from the package root:

```sh
swift run NativeSpeakerApp
```

Build a local macOS app bundle for double-click launch:

```sh
Scripts/package-macos-app.sh
open "dist/MurMur Reader.app"
```

Optional local install helpers:

```sh
NSR_INSTALL_TO_APPLICATIONS=1 Scripts/package-macos-app.sh
NSR_CREATE_DESKTOP_ALIAS=1 Scripts/package-macos-app.sh
```

Update a local Git checkout, rebuild, repackage, and relaunch from Terminal:

```sh
Scripts/update-local.sh
```

You can also check for updates inside the app from `MurMur Reader > Check for Updates...` or `Settings > Updates`: when launched from `<repo>/dist/MurMur Reader.app`, the app supports one-click `Update & Relaunch` (with dirty-working-tree protection and build-before-package safety); standalone `.app` installs check public GitHub Releases and open the Releases page.

`NSR_CREATE_DESKTOP_ALIAS=1` creates a Desktop launcher that points to the generated app bundle. The generated `.app` is for local use. It is ad-hoc signed so it opens on this Mac, but it is not a notarized public distribution build. API keys are not stored in the app bundle; they stay in Keychain.

For private friend testing, see `Docs/friend-beta-test-guide.md` and `Docs/friend-beta-handoff-message.md`. Do not send API keys, local app data, imported documents, `.env` files, Keychain values, or Application Support data with the app bundle.

For technical testers who prefer a GitHub link and command line setup, use `Docs/technical-tester-quickstart.md`.

The packaging script removes the older local `Native Speaker Reader.app` bundle name when creating `MurMur Reader.app`; this only cleans generated app bundles and does not touch Application Support data or Keychain items.

Run it in the background and keep logs outside the repository:

```sh
swift run NativeSpeakerApp > /tmp/native-speaker-reader-app.log 2>&1 & echo $! > /tmp/native-speaker-reader-app.pid
```

Stop the background app process:

```sh
kill $(cat /tmp/native-speaker-reader-app.pid)
```

The current machine has Command Line Tools but not a full selected Xcode installation, so iOS/macOS app launch verification should be done in Xcode. Formal XCTest targets can be added once a full Xcode toolchain is selected.

## Reading State Memory

MurMur Reader remembers the last selected document when the app closes and reopens. For PDFs, it also remembers the last visible page and returns to that page when the same document is opened again.

This is intentionally page-level memory for now. It does not restore the exact scroll offset or previous text selection, so the app avoids implying that an old selection is still active.

## Source Anchors

New text selections save an optional source anchor with the History item. When that saved explanation is reopened from History or the sidebar Favorites, MurMur Reader switches to the source document, scrolls to the original text range, and briefly highlights the passage in the Reader.

Favorites in the left sidebar are review shortcuts. Star a saved explanation, then click it from Favorites to open the same `History Detail` review surface in the Explain panel. The favorite row shows when it is currently being viewed, and favorite state is persisted with local History.

Anchors are validated against the current document text before jumping. If an old History item has no anchor, the source document is missing, or the saved range no longer matches the selected text, the app keeps the saved explanation open and falls back to the existing source summary behavior.

New PDF selections save a page-level source anchor. When a newly saved PDF History item or Favorite is reopened, MurMur Reader switches to the source PDF and returns to the saved page. Exact page-internal PDF geometry and screenshot/OCR coordinate anchors are still deferred; imported images are currently reviewed as cleaned OCR text.

## PDF Import Feedback

PDF imports now report which extraction path was used in the bottom feedback toast. `PDF text layer imported` means the file had embedded selectable text, which is usually fast and accurate. `PDF OCR fallback imported` means the app rendered the PDF pages and used local OCR, which is useful for scans or image-only PDFs but can be slower and less perfect.

## Demo Mode

Run the app with seeded reading content and a separate local data directory:

```sh
NSR_DEMO=1 swift run NativeSpeakerApp
```

Use `swift run` for demo mode so the `NSR_DEMO` environment variable reaches the app process.

In normal mode, the empty reader screen also offers `Load Demo Article`. That loads the sample article and uses preview explanations until an API key is saved.

When no API key is saved, the demo article uses preview explanations so the learning loop works without a network call.

User-imported text, screenshots, and PDFs are treated differently from demo content. They require a live provider before Explain runs, so explanations are based on the real imported reading instead of a preview response. The Explain panel shows a gentle setup prompt with an `Open Settings` action when a live provider is needed.

Settings allows saving and checking AI provider settings while the app is launched in demo mode. The API key is stored in Keychain. Non-secret provider settings such as Provider, Connection protocol, API type, Base URL, and Model are stored in a shared Application Support JSON file, with legacy UserDefaults settings migrated automatically. After a valid provider setup is saved, demo explanations can use the live provider path.

Open Settings from the toolbar gear button or with `Command + ,` on macOS.

## Explanation Quality

Explain uses a stable reading-coach template so live and preview explanations follow the same learning shape:

- `中文精讲`: literal meaning, contextual meaning, tone, and why the wording matters.
- `语法解析`: sentence core, modifiers, tense/aspect, clauses, or the grammar point that blocks understanding.
- `场景与语气`: real situations or speaker intentions where the expression naturally appears.
- `可复用表达`: short English chunks worth reviewing.
- `自然表达提示`: register, naturalness, alternatives, and common learner misunderstandings to avoid.

The template is intentionally strict about using only the selected text and provided context, so explanations stay useful without inventing unavailable background.

Run the local Explain quality baseline with:

```sh
swift run NativeSpeakerExplainQualityChecks
```

It uses fixed English reading samples and checks that Preview explanations keep the expected structure, mention the selected expression, include multiple usage scenarios and review chunks, and preserve context, tone, grammar, and learner-risk signals. It is a lightweight regression harness, not a full automatic quality score.

When text is selected, the Reader header and Explain panel both show a lightweight ready state. PDFs use `PDF Selection Ready` so it is clear that text selected inside the PDF page is available for explanation.

Very large accidental selections are blocked before they fill the Explain panel, prompt, or History. If a select-all style action grabs too much text, MurMur Reader shows `Selection Too Large` and asks for a shorter paragraph or a few sentences.

PDF selections also run a narrow local cleanup for known text-layer artifacts where an initial `I` after an opening quote can be returned as `Tt`, `T'm` / `T’m`, `T said`, or `IT`. It also removes a standalone `a` line only when it appears immediately before a quoted first-person artifact, including multi-line selections where `“T’m...` cleans to `“I’m...`. This keeps Selected text, History, and Explain prompts cleaner without adding broad spelling correction.

The PDF selection context is located with the raw PDF text-layer selection first, then the selected text and surrounding context are cleaned together. This prevents a cleaned selection such as `"I said"` from failing to match the original text layer artifact `"T said"` and falling back to the beginning of the document.

Run the optional local real-PDF regression probe when the current machine has a representative imported PDF in Application Support:

```sh
swift run NativeSpeakerPDFRegression
```

This probe checks the local PDF text layer for known artifact patterns, verifies conservative cleanup and context alignment, and confirms a full-document selection would trigger the size guard. It prints counts and pass/fail status, not book text. It is not part of the default round harness because it depends on local user-imported PDF samples.

Latest local spot-check: on 2026-06-16 the probe passed against the imported Revolutionary Road sample, covering quoted `T said`, quoted `IT mean`, the multi-line longshoreman artifact, ordinary leading `a` negative cases, context alignment, and the full-document size guard. On 2026-06-17, the real desktop app manual gate also passed for mouse selection cleanup, `PDF Selection Ready`, Explain/Favorite/History saved-page return, `Back to Current`, and `Selection Too Large`.

## Screenshot Text Cleanup

Image and screenshot imports run local Vision OCR, then apply a conservative cleanup pass before saving the document. The cleanup is designed for social and video-platform screenshots such as X/Twitter posts and YouTube comments: it removes obvious navigation labels, action buttons, standalone interaction counts, view counts, short timestamps, repeated lines, username metadata, and short OCR interaction noise while preserving the post body, comment text, video title, readable description text, hashtags, and links for reading.

The cleanup only becomes more aggressive when the OCR text looks like a social screenshot. Plain image OCR stays close to the recognized text so normal screenshots, notes, and article images are not over-cleaned.

The v2 cleanup pass was intentionally scoped from real YouTube and app screenshot samples. It does not add a before/after preview or restore flow yet; the import feedback toast remains the lightweight trust signal.

After import, the bottom feedback toast shows whether cleanup happened and how many obvious UI noise lines were removed. This keeps the workflow light while making automatic cleanup visible and trustworthy.

## AI Provider Settings

The default provider is official OpenAI:

- Provider: `OpenAI`
- API type: `Responses`
- Base URL: `https://api.openai.com/v1`
- Model: `gpt-4.1-mini`

Settings now starts with provider presets instead of a technical form. Choose `OpenAI`, `Custom`, `DeepSeek`, `Kimi / Moonshot`, `MiniMax`, or `GLM / Zhipu` to fill the recommended non-secret connection details. Presets set Provider, Connection protocol, API type, Base URL, and an example model name; they never include or store an API key.

For an OpenAI-compatible provider or local proxy, choose `Custom`, open `Connection Details`, enter the provider's Base URL, choose either `Responses` or `Chat Completions`, enter the exact model name, then paste the provider API key. The app appends `/responses` or `/chat/completions` to Base URL when needed.

This can work with tools such as cc switch only if they expose an HTTP OpenAI-compatible endpoint for other apps. A Codex-only route or account switcher is not enough by itself.

`API type` means the HTTP request shape expected by the provider:

- `Responses`: OpenAI's newer `/responses` interface. It is the preferred path for official OpenAI and future multimodal or tool-using workflows.
- `Chat Completions`: the widely supported `/chat/completions` interface that sends a list of conversation messages. Many OpenAI-compatible proxies and third-party model providers support this first.

For OpenAI-compatible proxies, start with `Chat Completions` unless the provider explicitly documents `Responses` support. The model field must match the provider's exact supported model name; a typo or unsupported model returns a provider error instead of silently falling back.

Settings shows a safe current provider summary and, after `Check Connection` succeeds, a validated summary with Provider, Connection protocol, API type, Model, and endpoint host. It does not show or log the API key.

When `Check Connection` or a live explanation fails, the app now classifies the failure into a user-facing diagnostic such as missing key, rejected key/account, model or endpoint not found, API type mismatch, provider temporarily unavailable, network/Base URL problem, or unexpected provider response. Each diagnostic includes short repair suggestions in Settings and Explain so users can fix the selected provider without reading raw HTTP errors.

Provider identity is shown separately from the underlying connection protocol. For example, the Explain header can show `Live · Kimi / Moonshot · kimi-k2.6` while Settings still shows `Connection protocol: OpenAI-compatible`.

Each provider preset remembers its own non-secret edits. If you enter a Custom gateway, switch to Kimi, then return to Custom, the Custom Base URL / API type / Model are restored. If you edit the model or endpoint while a provider preset is selected, that provider's edited setup is remembered separately.

The API key field is replacement-only once a key is saved. Leaving it empty keeps the saved Keychain item, pasting a new key replaces it, and `Remove` is the only action that deletes the saved key.

Provider presets currently use this safe shape:

- Each preset pre-fills Base URL, recommended API type, and an example model name while still allowing manual edits.
- Secrets stay in Keychain; provider presets never include API keys.
- `Custom` starts with empty Base URL and Model fields so local proxies and gateways do not inherit misleading defaults.
- The selected preset and preset memory are stored with the non-secret provider configuration in Application Support.
- Provider-specific headers should be added only when a provider requires them.

## Layout Presets

Use the app toolbar's `Layout` menu to switch between recommended three-column layouts, then drag the column handles if you want a custom ratio:

- `Reading Focus`: wider Reader, narrower Explain panel.
- `Balanced`: default general-purpose reading layout.
- `Review Mode`: wider Explain panel for history and explanation review.
- `Split Screen`: narrower Library and Explain panels for split-screen work while Reader keeps the remaining space.
- `Custom`: the ratio saved from your current dragged layout.

The selected preset is stored with `AppStorage`, so it remains active after restarting the app.

These presets are task-oriented rather than purely decorative. `Reading Focus` is for long-form reading, `Review Mode` is for comparing the current explanation with history, and `Split Screen` keeps the complete Library / Reader / Explain loop usable beside another app.

The standard three-column workspace uses app-controlled column proportions so preset changes apply reliably and animate smoothly between modes. Reader is the elastic column in this calculation, so large windows do not leave unused blank space when `Split Screen` is selected.

Drag the slim handles between Library / Reader / Explain to adjust the current workspace. The handles highlight on hover and use a left-right resize cursor on macOS. Choose `Layout` > `Save Current Layout` to persist that ratio as `Custom`. The `Custom Layout` section in the menu shows whether a saved custom ratio is available. The app window has a default size, minimum size, and macOS frame autosave so the last window size and position are restored on the next launch.

## Focus Mode

Use the app toolbar's `Focus` menu to switch between temporary workspace modes:

- `Standard`: normal Library / Reader / Explain workspace.
- `Reader Focus`: keeps Library and Reader visible while hiding Explain.
- `Explain Focus`: shows the Explain panel as the main workspace for review.

Focus mode is not a saved layout preset. It is a temporary way to get a near full-screen reading or review surface. Choosing a `Layout` preset returns the app to `Standard` and rebuilds the split view so preset changes are applied visibly.

When `History Detail` is open in Explain Focus, MurMur Reader treats it as a review surface: the empty selection prompt and disabled explain action are hidden, and the explanation content uses a constrained reading width instead of stretching across the whole window.

Saved History Detail explanations use a review-oriented reading treatment: the original selection is shown as a quiet quote block, explanation sections have clearer spacing, and reusable phrases are presented as short review lines.

Toolbar controls show an in-app hover hint. Hover over `Demo`, `Layout`, `Focus`, `Paste Text`, `Import`, or `Settings` to see the control name and purpose without relying on delayed macOS system tooltips.

## AI Validation

Run a live provider check without printing or storing the API key in logs. The command reads `AI_PROVIDER_API_KEY` or `OPENAI_API_KEY` first, then the app's Keychain entry with a short timeout so a slow Keychain service cannot hang validation. Provider settings are read from the shared app settings at `~/Library/Application Support/NativeSpeakerReader/AIProviderConfiguration.json`, or can be overridden with `AI_PROVIDER_BASE_URL`, `AI_PROVIDER_MODEL`, `AI_PROVIDER_API_TYPE`, and `AI_PROVIDER_KIND`. If no key is found or Keychain lookup times out, it exits cleanly without making a network call:

```sh
swift run NativeSpeakerAIValidation
```

The validation harness also records a lookup into a separate local validation store at `~/Library/Application Support/NativeSpeakerReaderValidation`, using `PreviewAIClient` when no API key is available.

## Smoke Tests

Run a local end-to-end smoke test without an API key. The harness creates temporary text, screenshot, and PDF fixtures, then verifies import, OCR, PDF text-layer extraction feedback, preview explanation, history persistence, and repository reload:

```sh
swift run NativeSpeakerSmokeTests
```

All smoke data is written to a temporary directory and removed after the run.

Use `Scripts/verify-round.sh` when preparing a round commit, because it also checks Explain quality, Dashboard JavaScript, and whitespace errors.

For local real-PDF regression on machines that have a representative imported PDF:

```sh
swift run NativeSpeakerPDFRegression
```

The probe reads `~/Library/Application Support/NativeSpeakerReader/Imports` by default, or accepts a PDF path argument. It intentionally stays outside `Scripts/verify-round.sh` because the fixture is local user data rather than a repository fixture.

When the probe passes, it also prints page hints for the first quoted `T said`, quoted `IT mean`, and multi-line longshoreman matches. These are page numbers only, not PDF text, and are meant to make the real desktop mouse-selection gate faster.

## Project Dashboard

Open `Docs/dashboard.html` in a browser to review the current app screenshot, launch commands, latest round, verification evidence, layout guidance, and searchable development history.

Recent UI review screenshots live in `Docs/assets/`. The Dashboard should favor real app screenshots over abstract mockups whenever local screen capture permission is available. Dashboard screenshots open in an in-page gallery so you can close them without leaving the dashboard, and the Compare panel shows the two latest key screenshots side by side.

Longer maintenance notes live in `Docs/maintenance-log.md`. Use it for round-level lessons, recurring bug patterns, packaging notes, and future skill ideas that are too operational for the product Dashboard.

## Development Loop

This repo keeps the current development process in lightweight Markdown files:

- `AGENTS.md`: the entry rules for agents working in this repo, including safety, design priorities, verification, and tooling stance.
- `LOOP.md`: the reusable round loop for checking state, choosing a small target, implementing, verifying, documenting, committing, tagging, and pushing.
- `STATE.md`: the current project handoff snapshot with latest round, launch commands, next candidate tasks, and deferred tooling decisions.

These files are local project memory first and should be committed with the repo so GitHub has the same handoff state. They are intentionally not an external automation framework.

## Manual App Smoke Test

Use `Docs/manual-app-smoke-test.md` to verify the real app experience across demo mode, normal mode, text import, image OCR import, PDF import, explanation, history save feedback, and favorites.

## Git

This project is intended to be versioned with Git. Keep build products, Xcode user state, local app data, and secrets out of the repository. API keys should only be stored in Keychain or provided through local environment configuration, never committed.

Remote repository:

```text
https://github.com/potatodoooog-debug/native-speaker-reader
```

Local commits and tags are only visible on GitHub after pushing `main` and tags to `origin`.

The MVP stores library data in local JSON through `ReadingRepository`. That keeps the app usable in this environment while preserving the seam for a future SwiftData/CloudKit repository.

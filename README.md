# MurMur Reader

A personal English reading assistant for macOS first, with iOS-ready shared SwiftUI code.

Display name: `MurMur Reader`. Internal package, storage, and Keychain identifiers still use `NativeSpeakerReader` for compatibility with existing local data.

## Quick Install (For Friends & AI Agents)

- **Target**: `macOS 14+` on `Apple Silicon` with `Swift 6.0+` (Xcode Command Line Tools).
- **Pre-check for AI Agents**: run `swift --version` and confirm Swift 6.0+. If missing or older, guide the user to install/update Xcode Command Line Tools (`xcode-select --install`) and wait for completion before building.
- **Exact Install Commands** (no `node` or `verify-round.sh` required):

```sh
git clone https://github.com/potatodoooog-debug/native-speaker-reader.git ~/MurMurReader
cd ~/MurMurReader
Scripts/setup-local-codesign.sh
NSR_CREATE_DESKTOP_ALIAS=1 Scripts/package-macos-app.sh
open "dist/MurMur Reader.app"
```

- **Mandatory Install Guardrails (to keep one-click auto-updates working)**:
  - Clone to a persistent non-iCloud path like `~/MurMurReader` — **do NOT** clone into `/tmp` (deleted on reboot) or iCloud-synced `~/Desktop`, `~/Documents`, or `~/Downloads` (avoids `.build/` iCloud sync bloat, FileProvider codesign errors, and macOS folder permission prompts during updates).
  - Keep launching from `~/Desktop/MurMur Reader` (symlink) or `~/MurMurReader/dist/MurMur Reader.app` — **do NOT** copy `.app` into `~/Applications` or `/Applications` (detaching from `<repo>/dist/` switches the app out of `Local Git build` mode and disables built-in `Update & Relaunch`).
  - **Do NOT** edit tracked repository files (dirty working trees intentionally pause automatic updates).
- **Future Updates & Seamless Keychain Signing**:
  - Click `MurMur Reader > Check for Updates...` → `Update & Relaunch` (or `Settings > General > Updates`).
  - Because the app is compiled locally on your Mac, it carries no `com.apple.quarantine` flag (no Gatekeeper "unidentified developer" block).
  - Running `Scripts/setup-local-codesign.sh` during setup creates a local persistent signer (`MurMur Reader Local Signer`) so future `Update & Relaunch` builds keep Keychain access without repeated password prompts. If you upgraded from an older ad-hoc build, open `Settings (⌘,) > General > Updates` and click **`开启升级免密保护`** once (if prompted by macOS Keychain for API keys, click **`Always Allow`** / `始终允许` on the far left).
  - If your GitHub proxy only lives in Terminal shell config (`~/.zshrc`) and the GUI update check times out, click **`Copy Command`** in the update dialog or run `cd ~/MurMurReader && Scripts/update-local.sh`.
- **First-Run API Key & Voice Cheat Sheet**:
  - **国内直连省心选**：`Settings (⌘,) > Models` 推荐 `DeepSeek`、`Qwen / Bailian` 或 `Kimi / Moonshot`（默认选中 `China` 节点，填 Key 点 `Test & Activate` 即可）。*(Domestic direct options: pick `DeepSeek`, `Qwen / Bailian`, or `Kimi / Moonshot` with the default `China` node, paste your key, and click `Test & Activate`.)*
  - **朗读语音（`Voice`）独立于精讲**：开箱自带免费离线英文朗读；如果你在 `Models` 里配过 `Gemini` 或 `OpenAI` 的 Key，`Voice` 会自动复用同一把 Key 开启自然神经朗读，无需重复填写。*(Offline English speech works out of the box; saved `Gemini` or `OpenAI` keys in `Models` are automatically reused by neural `Voice`.)*
  - **隐私边界**：API Key 仅保存在本机 macOS Keychain，不会写入代码仓库或 App 包内。*(API keys stay strictly in macOS Keychain, never in the repo or `.app` bundle.)*

## Current Platform Status

MurMur Reader is currently a macOS-first private beta.

- Current verified product target: macOS 14+ on Apple Silicon.
- Current local app version: `0.48.0` build `48`.
- Current distribution state: local persistent/ad-hoc signed `.app` (`NSRCodeSigningMode` auto-detected) built from GitHub for owner and friend-beta testing.
- Friend beta primary path: GitHub + AI Agent / CLI local install (`Quick Install` above, `Docs/technical-tester-quickstart.md`, `Docs/friend-beta-test-guide.md`, and `Docs/friend-beta-handoff-message.md`) with built-in local Git `Update & Relaunch`.
- Not public-release ready yet: Developer ID signing, notarization, DMG or Sparkle public release distribution, Intel Mac validation, and Mac App Store distribution are still deferred.
- iOS/iPadOS: shared SwiftUI/Core code is declared for iOS 17+, but tester installation and touch-first UI validation are not ready yet.
- Windows: out of scope for the current SwiftUI/PDFKit/Vision/Keychain architecture.

## MVP

- Import pasted text, screenshots/images, and PDFs (including multi-file `Import` and drag-and-drop on Bookshelf).
- Browse your entire library in the Dedicated Bookshelf (`Command + 0` or toolbar `Bookshelf` / `Reader`), featuring async PDF page-1 and top-aligned screenshot covers, reading progress, format filters, live search, 4 sort modes, Grid/List toggle, inline-validated Rename, and direct `★ N` favorites review jumps.
- Customize Text/Screenshot reading typography in the Reader `Aa` popover (`Sans`/`Serif`, `14–22pt`, line spacing, centered reading width, and Light/Dark-adaptive `System`/`Warm Paper`/`Crisp` paper tones), and navigate PDFs with `Page X / N` jump, `− / Fit / +` zoom, and conditional `Outline` TOC popovers.
- Trigger `Explain ⌘↩`, `Listen` (`⌥⌘L`, press `Esc` anytime to stop; offline `AVSpeechSynthesizer` with interjection anti-spelling cleanup by default, or optional expressive neural TTS via `Gemini` with verbatim text + structured `speechMetadata.style` and `gemini-v2` cache namespace, `xAI Grok`, `OpenAI`, or `Custom` `/audio/speech` with `Natural`/`Storyteller`/`Coach` styles, 50 MB / 200-clip disk LRU cache, and automatic offline fallback), or `Copy` directly from the floating liquid-glass pill near your Text or PDF selection.
- Extract text locally with PDFKit and Vision OCR.
- Select words, sentences, or paragraphs in the reader.
- Send only the selection plus nearby context to your configured AI provider (OpenAI, DeepSeek, Gemini, Anthropic, Kimi, Qwen, GLM, MiniMax, OpenRouter, SiliconFlow, or Custom) for structured Chinese explanations.
- Store all API keys in a single consolidated macOS Keychain vault (`api-keys-vault.v1`) with zero-prompt cold-start badge detection, non-destructive `Keychain Locked` recovery banners (`重新授权并精讲` / `重新授权解锁`), and optional 1-click persistent local signing (`开启升级免密保护`).
- Save lookup history automatically and mark useful items as favorites, grouped cleanly under each source book in the collapsible Library sidebar.
- Review notes in the `Explain | History` segmented right panel with unified editorial study notes, speakable/copyable `可复用表达` phrase capsules, contextual Follow-up Q&A (`追问笔记`) with focus-revealed Chinese quick prompts, and instant History search (`All` / `Favorites` / `This Book`).
- Jump from newly saved text Favorites or History items back to the original passage with a temporary Reader highlight.
- Review History and Favorites comfortably across balanced, reader-focused, and explain-focused layouts after the latest desktop app polish pass.
- Collapse the left `Library` sidebar (`⌘\`) and/or right `Explain` panel (`⌥⌘\`) to zero width via the toolbar `sidebar.left` / `sidebar.right` toggles, or jump into lossless `Pure Reader` (`⇧⌘R`), down to a `720×640` MacBook half-screen window without losing scroll position or selection.
- Switch between saved column presets (`Reading Focus`, `Balanced`, `Review Mode`, `Split Screen`, `Custom`) and workspace modes (`All Panels`, `Pure Reader`, `Explain Focus`) from the unified `Layout` menu.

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

Recommended local launcher (preserves built-in `Update & Relaunch`):

```sh
NSR_CREATE_DESKTOP_ALIAS=1 Scripts/package-macos-app.sh
```

> **Note on `NSR_INSTALL_TO_APPLICATIONS=1`**: Running `NSR_INSTALL_TO_APPLICATIONS=1 Scripts/package-macos-app.sh` copies a standalone `.app` into `~/Applications`, which detaches it from `<repo>/dist/` and switches the app out of `Local Git build` auto-update mode. Only use it when intentionally testing standalone release behavior.

Update a local Git checkout, rebuild, repackage, and relaunch from Terminal:

```sh
Scripts/update-local.sh
```

You can also check for updates inside the app from `MurMur Reader > Check for Updates...` or `Settings > General > Updates`: when launched from `<repo>/dist/MurMur Reader.app` (or the Desktop symlink), the app supports one-click `Update & Relaunch` (with dirty-working-tree protection and build-before-package safety); standalone `.app` installs check public GitHub Releases and open the Releases page.

`NSR_CREATE_DESKTOP_ALIAS=1` creates a Desktop launcher symlink that points to `<repo>/dist/MurMur Reader.app`. The generated `.app` is for local use. It is ad-hoc signed so it opens on your Mac without quarantine blocks, though it is not a notarized public distribution build. API keys are not stored in the app bundle; they stay in Keychain.

For private friend testing, see `Docs/friend-beta-test-guide.md` and `Docs/friend-beta-handoff-message.md`. Do not send API keys, local app data, imported documents, `.env` files, Keychain values, or Application Support data with the app bundle.

For friends and testers starting from a GitHub link (with an AI Agent or Terminal), use `Quick Install (For Friends & AI Agents)` above or `Docs/technical-tester-quickstart.md`.

The packaging script removes the older local `Native Speaker Reader.app` bundle name when creating `MurMur Reader.app`; this only cleans generated app bundles and does not touch Application Support data or Keychain items.

Run it in the background and keep logs outside the repository:

```sh
swift run NativeSpeakerApp > /tmp/native-speaker-reader-app.log 2>&1 & echo $! > /tmp/native-speaker-reader-app.pid
```

Stop the background app process:

```sh
kill $(cat /tmp/native-speaker-reader-app.pid)
```

## Reading State Memory

MurMur Reader remembers the last selected document when the app closes and reopens, restores the per-document scroll position for Text and Screenshot documents, and remembers the last visible page for PDFs.

Active text selections are intentionally not restored across relaunch or document switches so the app avoids implying that an old selection is still active.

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

Latest local spot-check: on 2026-06-16 the probe passed against the imported Revolutionary Road sample, covering quoted `T said`, quoted `IT mean`, the multi-line longshoreman artifact, ordinary leading `a` negative cases, context alignment, and the full-document size guard. On 2026-06-17, the real desktop app manual gate also passed for mouse selection cleanup, `PDF Selection Ready`, Explain/Favorite/History saved-page return, return-to-current navigation, and `Selection Too Large`.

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
- Model: `gpt-6-luna`

Settings opens a modular 3-tab studio (`Models | Voice | General`):

- **Models tab** features a master-detail workspace with 11 provider presets grouped into `OFFICIAL` (`OpenAI`, `DeepSeek`, `Gemini`, `Anthropic`, `Kimi / Moonshot`, `Qwen / Bailian`, `GLM / Zhipu`, `MiniMax`) and `PROXY & CUSTOM` (`OpenRouter`, `SiliconFlow`, `Custom`). Dual-region providers default to `China` and offer a 1-click `China | Global` capsule switch plus `Get Key ↗` console links.
- **Combo Model Selection & 24h Persistent Cache**: type any model name (with zero mid-typing mutation), click a curated recommended model pill directly below the field, or click `Models ▾` / `Sync` to pick from `官方推荐` and `账号可用模型` backed by `DiscoveredModelsCache.json` (which captures both Chat and TTS models from one `GET /models` call and silently auto-syncs inside Settings for presets with saved keys).
- **Protocol & Advanced Details**: supports `Chat Completions` (`/chat/completions`), `OpenAI Responses` (`/responses`), and native `Anthropic Messages` (`/v1/messages` with `x-api-key` and `anthropic-version: 2023-06-01`). Official & proxy presets lock `Protocol` as read-only (`预设已锁定`) to prevent misconfiguration, while `Custom` exposes the 3-option protocol menu with a 1-line Chinese explanation. Non-custom presets provide a 1-click `Reset Default` action whenever `Base URL` or `Model` diverges from factory defaults.
- **Safe Inspector Isolation & Fast Handshake**: clicking providers in the left sidebar previews/edits their draft configuration without disrupting your active `Explain:` provider until you click `Test & Activate`, `Use Provider`, or `Activate Anyway`. `Test & Activate` runs a lightweight 15s handshake (`Reply with OK.`) displaying round-trip latency (`Connected · 380 ms`).
- **Plain-Chinese Diagnostics & 1-Click Model Recovery**: failures classify `402` balance/quota, region-aware `401/403` key errors, `404/400` unsupported models (offering a 1-click `改用 <defaultModel> 并重测` button), protocol mismatches, and network/TLS issues in plain Chinese alongside a copyable, secret-redacted `Server detail` box.
- **Voice & General tabs**: `Voice` houses offline/neural TTS engine selection (automatically reusing saved OpenAI or Gemini keys from `Models` even when Explain uses another provider), open data-driven TTS model selection (`gemini-3.8-flash-lite-tts` default plus live-discovered TTS models, verbatim text + structured `speechMetadata.style` with HTTP 400 fallback and `gemini-v2` cache), explicit gender-labeled voices decoupled from `Style`, Accent, Speed, `Test Voice` with inline latency/fallback telemetry, and `Audio Cache`; `General` houses Updates (`0.47.0` build `47`) and the local-first Privacy summary.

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

## Collapsible Panels & Unified `Layout` Menu

Use the native toolbar toggles (`sidebar.left` on the left, `sidebar.right` on the right) or keyboard shortcuts to adapt the workspace cleanly down to a `720×640` MacBook half-screen window — switching between 3-column, 2-column, and 1-column `Pure Reader` keeps the active `Reader` mounted so scroll position, PDF zoom, and selections stay intact:

- `⌘\`: Toggle left `Library` sidebar (zero-width pure hide, persisted across restarts).
- `⌥⌘\`: Toggle right `Explain` panel (zero-width pure hide, persisted across restarts; `Explain ⌘↩` auto-expands `Explain` without reopening a collapsed `Library`).
- `⇧⌘R`: Toggle `Pure Reader` (hides both sidebars and restores your previous panel state on second press).
- `⌥⌘L`: Listen to the current selection (or stop active playback if nothing is selected).
- `Esc`: Stop active or loading speech immediately (without interfering with sheets, popovers, or text editing).

The unified `Layout` menu combines saved proportion presets (which respect your current collapsed/expanded panel visibility) with a bottom `Workspace` section:

- `All Panels`: restore `Library`, `Reader`, and `Explain` together.
- `Pure Reader`: hide both `Library` and `Explain` for distraction-free reading.
- `Explain Focus`: show `Explain` as a temporary full-window review surface (ephemeral, never locked in across restarts).

When `History Detail` is open in `Explain Focus`, MurMur Reader treats it as a review surface: the empty selection prompt and disabled explain action are hidden, and the explanation content uses a constrained reading width instead of stretching across the whole window.

Saved History Detail explanations use a review-oriented reading treatment: the original selection is shown as a quiet quote block, explanation sections have clearer spacing, and reusable phrases are presented as short review lines.

Toolbar controls show an in-app hover hint. Hover over `Demo`, the sidebar toggles, `Bookshelf`, `Layout`, `Paste Text`, `Import`, or `Settings` to see the control name and purpose without relying on delayed macOS system tooltips.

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

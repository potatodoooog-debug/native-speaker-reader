# MurMur Reader Friend Beta Test Guide

Use this guide for private macOS friend testing (`0.48.0` build `48`). This is a private beta, not a public release.

## Current Scope

- Status: private friend beta (`0.48.0` build `48`).
- Target testers: trusted macOS friends — **both technical and non-technical friends** using an AI Agent (Claude Code, Codex, Antigravity, Cursor) or Terminal.
- Primary goal: confirm a friend can install via GitHub + AI Agent/CLI, use `Update & Relaunch`, configure an AI key safely, and complete the full select → explain → listen → follow-up → review loop.
- Supported platform: macOS 14+ on Apple Silicon with Swift 6.0+ (Xcode Command Line Tools).
- Supported now: built-in local Git `Update & Relaunch`.
- Deferred: Developer ID signing, notarization, public DMG/Sparkle distribution, Intel Mac validation, iOS/iPadOS tester builds, Windows, and Mac App Store distribution.

## What To Send

Send the GitHub repository link along with the ready-to-paste message in `Docs/friend-beta-handoff-message.md`:

- Repository: `https://github.com/potatodoooog-debug/native-speaker-reader`
- Handoff message (with direct-to-Agent prompt): `Docs/friend-beta-handoff-message.md`
- Detailed quickstart (optional): `Docs/technical-tester-quickstart.md`
- Emergency fallback only: sharing a manual `.zip` of `.app` is reserved strictly as an un-notarized emergency fallback when a tester cannot run Xcode Command Line Tools (`swift --version`), since zipped builds trigger macOS Gatekeeper prompts and cannot use `Local Git build` auto-updates.

Do not send API keys, local app data, imported PDFs, screenshots containing private reading text, `.env` files, Keychain values, or Application Support data.

## Install And Open (GitHub + AI Agent / Terminal)

1. Confirm `swift --version` reports Swift 6.0+ (if missing, run `xcode-select --install` and wait for completion).
2. Clone into `~/MurMurReader` (a persistent non-iCloud path — **do NOT** clone into `/tmp`, `~/Desktop`, `~/Documents`, or `~/Downloads`):
   ```sh
   git clone https://github.com/potatodoooog-debug/native-speaker-reader.git ~/MurMurReader
   cd ~/MurMurReader
   Scripts/setup-local-codesign.sh
   NSR_CREATE_DESKTOP_ALIAS=1 Scripts/package-macos-app.sh
   open "dist/MurMur Reader.app"
   ```
3. Launch afterward from `~/Desktop/MurMur Reader` (symlink) — **do NOT** copy `.app` into `~/Applications` or `/Applications`, and **do NOT** edit tracked repository files (both break built-in `Update & Relaunch`).
4. Locally compiled `.app` bundles carry **no `com.apple.quarantine`** flag, so there is no Gatekeeper "unidentified developer" block.

### Updating Later (`Update & Relaunch`)

- Click `MurMur Reader > Check for Updates...` (or `Settings > General > Updates`) and confirm `Mode` displays `Local Git build`.
- When an update is available, click `Update & Relaunch`.
- Running `Scripts/setup-local-codesign.sh` (or clicking **`开启升级免密保护`** inside `Settings > General > Updates`) keeps future `Update & Relaunch` builds signed with the same persistent local identity so macOS Keychain stops prompting repeatedly. If prompted once for saved API keys, click **`Always Allow`** (`始终允许`) on the far left.
- If your GitHub proxy only lives in `~/.zshrc` and GUI `Check for Updates...` times out, click **`Copy Command`** in the update dialog or run `cd ~/MurMurReader && Scripts/update-local.sh`.

Pass signal: the tester opens MurMur Reader from `~/Desktop/MurMur Reader` cleanly without Gatekeeper warnings and sees `Local Git build` in `Check for Updates...`.

## First-Run Reading Loop

1. Launch the app; confirm empty `Bookshelf` opens cleanly.
2. Click `Load Demo Article`.
3. Select a short sentence in the Reader and confirm the floating pill (`Explain ⌘↩`, `Listen`, `Copy`) appears cleanly.
4. Click `Explain ⌘↩` (or press `⌘↩`) and confirm a structured Chinese explanation appears.
5. Test `Listen` (offline speech works out of the box) and `Copy`, plus `追问笔记` (`Ask a follow-up...` + Chinese quick prompts) at the bottom of the note.
6. Favorite (`★`) the saved explanation, expand the book's `★ N` pill in the left Library sidebar, open the saved note, and click `← Current` to return.
7. Try `Bookshelf (⌘0)`, collapsible sidebars (`⌘\` / `⌥⌘\`), `Pure Reader (⇧⌘R)` + unified `Layout` menu, `⌥⌘L` / `Esc` speech shortcuts, and Reader `Aa` typography / `Warm Paper`.

Pass signal: the tester understands the select → explain → listen → follow-up → save → review loop.

## Live Provider Setup & Voice Cheat Sheet

Quick tips to share with testers:

- **国内直连省心选**：`Settings (⌘,) > Models` 推荐 `DeepSeek`、`Qwen / Bailian` 或 `Kimi / Moonshot`（默认选中 `China` 节点，填 Key 点 `Test & Activate` 即可）。
- **朗读语音（`Voice`）独立于精讲**：开箱自带免费离线英文朗读；在 `Models` 里配过 `Gemini` 或 `OpenAI` 的 Key 后，`Voice` 会自动复用同一把 Key 开启自然神经朗读，无需重复填写。
- **隐私边界**：API Key 仅保存在本机 macOS Keychain，不会写入代码仓库或 App 包内。

Steps:

1. Open `Settings (⌘,)` (`Models | Voice | General`) from the toolbar gear button or `Command + ,`.
2. Choose a provider preset (e.g., `DeepSeek`, `Qwen / Bailian`, `Kimi / Moonshot`, `Gemini`, `OpenAI`, or `Anthropic`).
3. Paste an API key only if the tester has one and is comfortable using it.
4. Test `Models ▾` / `Sync` if desired, then click `Test & Activate`.
5. Switch to `Voice` to test offline speech or neural TTS (`Test Voice` shows inline latency or fallback status).
6. Check `General` (`0.48.0 (build 48)` and `Update signing`).

Pass signal: Settings feels understandable, Key status is clear, `Test & Activate` gives actionable Chinese diagnostics on errors, and `Test Voice` responds cleanly.

## Text, Screenshot, Or PDF Test

Ask the tester to try one real item (`Paste Text`, drag-and-drop onto `Bookshelf`, or `Import`):

- A short English article paragraph,
- An English social/video screenshot, or
- A text-based English PDF (`Page X / N`, zoom, `Outline`).

Then select a sentence → `Explain ⌘↩` → ask a `追问笔记` follow-up → Favorite (`★`) → reopen from `History` or sidebar `★ N`.

Pass signal: the app works smoothly on the tester's own material, not only the demo article.

## What Feedback To Collect

Ask for plain observations plus the Next-Milestone Vote:

- Did AI Agent / Terminal install into `~/MurMurReader` succeed cleanly?
- What was the first confusing moment?
- Did `Settings (⌘,)` (`Models | Voice | General`) and `Test & Activate` feel safe and clear?
- Did the floating pill (`Explain ⌘↩`, `Listen`, `Copy`), `追问笔记`, `Bookshelf`, and `← Current` feel natural?
- Did PDF selection or screenshot OCR work if they tried their own file?
- Did `Check for Updates...` show `Local Git build` (`0.48.0 (build 48)`) and green `Update signing`?
- **Next-Milestone Vote** (which 1–2 matter most for R92+):
  - Lighter import (clipboard screenshot paste, web article URL import, EPUB)
  - Better retention & review (persistent in-text highlights, flashcard review, Markdown/Anki export)
  - Faster reading & navigation (streaming Explain output, in-document Find `⌘F`, exact PDF page highlight jump)
  - Other

If they share screenshots, remind them to avoid exposing API keys, private text, or account pages.

## Known Limits For This Beta

- Private beta built locally from GitHub (`0.48.0` build `48`); not a notarized public DMG yet.
- Intended for macOS 14+ Apple Silicon first (iOS/iPadOS, Intel Mac, and Windows out of scope).
- Exact PDF page-internal highlight coordinates and OCR screenshot coordinates are deferred (PDF favorites jump to the saved page).
- Automatic updates require keeping the repo clean at `~/MurMurReader` and launching via `~/Desktop/MurMur Reader` or `<repo>/dist/MurMur Reader.app`.

## Owner Pre-Flight Checklist

Before sending the handoff message:

```sh
Scripts/verify-round.sh --no-ai-validation
```

Then confirm:

- `README.md` (`Quick Install`), `Docs/technical-tester-quickstart.md`, `Docs/friend-beta-test-guide.md`, and `Docs/friend-beta-handoff-message.md` are pushed to `origin/main`.
- No secrets, `.env` values, Keychain data, or private reading data are committed.
- The tester knows this is a private beta and can stop at any point.

# Technical Tester Quickstart

Use this path as the primary install and test guide for **both technical and non-technical friends** using an AI Agent (Claude Code, Codex, Antigravity, Cursor) or Terminal.

## Scope

- Private friend beta, not a public release.
- Current supported tester target: macOS 14+ on Apple Silicon with Swift 6.0+ (Xcode Command Line Tools).
- Current app version: `0.48.0` build `48`.
- Built-in updater: one-click local Git `Update & Relaunch` is supported when installed via the Fast Path below.
- Still deferred: public notarized DMG / Sparkle release, iOS/iPadOS tester builds, Intel Mac validation, and Windows.

## Fast Path

```sh
swift --version   # Confirm Swift 6.0+ (if missing, run: xcode-select --install)
git clone https://github.com/potatodoooog-debug/native-speaker-reader.git ~/MurMurReader
cd ~/MurMurReader
Scripts/setup-local-codesign.sh
NSR_CREATE_DESKTOP_ALIAS=1 Scripts/package-macos-app.sh
open "dist/MurMur Reader.app"
```

Install guardrails (important):

- Keep the repo at `~/MurMurReader` (a persistent non-iCloud path — **do NOT** clone into `/tmp`, `~/Desktop`, `~/Documents`, or `~/Downloads`).
- Launch from `~/Desktop/MurMur Reader` (symlink) or `~/MurMurReader/dist/MurMur Reader.app` — **do NOT** copy `.app` into `~/Applications` or `/Applications` (doing so disables built-in `Update & Relaunch`).
- **Do NOT** edit tracked repository files (dirty working trees intentionally pause auto-updates).
- Because the `.app` is compiled locally on your Mac, it carries no `com.apple.quarantine` flag and opens without Gatekeeper "unidentified developer" blocks.

> **Optional Developer Check**: `Scripts/verify-round.sh --no-ai-validation` runs the full Swift build/test suite plus `node`-based `Docs/dashboard.html` script linting. Testers do **not** need `node` or `verify-round.sh` to install and run MurMur Reader.

## Updating Later

- Open `MurMur Reader > Check for Updates...` (or `Settings > General > Updates`) and click `Update & Relaunch`.
- With `Scripts/setup-local-codesign.sh` (or 1-click **`开启升级免密保护`** inside `Settings > General > Updates`), future `Update & Relaunch` builds keep the same local signing identity (`MurMur Reader Local Signer`) so macOS Keychain stops asking for your password after every update. If prompted once for saved API keys, click **`Always Allow`** (`始终允许`) on the far left rather than pressing Return on `Allow`.
- If your GitHub proxy only lives in Terminal (`~/.zshrc`) and the GUI update check times out, click **`Copy Command`** in the update dialog or run `cd ~/MurMurReader && Scripts/update-local.sh`.

## What To Test (Full `0.48.0` Loop)

1. Launch from `~/Desktop/MurMur Reader`: confirm empty Bookshelf opens cleanly → click `Load Demo Article`.
2. Select a sentence in Reader: confirm the floating pill (`Explain ⌘↩`, `Listen`, `Copy`) appears cleanly → trigger `Explain ⌘↩` → test `Listen` (`⌥⌘L`, press `Esc` to stop) and `Copy`.
3. On the study note: test Favorite (`★`), interactive `可复用表达` phrase chips, and `追问笔记` (`Ask a follow-up...` + Chinese quick chips).
4. Test collapsible left/right sidebars (`⌘\` / `⌥⌘\`), `Pure Reader` (`⇧⌘R`), the unified `Layout` menu (`All Panels`, `Pure Reader`, `Explain Focus`), `720pt` half-screen resizing, `★ N` favorites review & `← Current`, `Bookshelf (⌘0)`, and Reader `Aa` typography / warm paper.
5. Open `Settings (⌘,)` (`Models | Voice | General`): pick a provider (e.g., `DeepSeek` / `Qwen` / `Kimi` / `Gemini` / `OpenAI` / `Anthropic`), paste your own key if comfortable, test `Models ▾` / `Sync` and `Test & Activate`, then try explaining your own text, screenshot, or PDF (`Page X / N`, zoom, `Outline`).
6. In `Settings > Voice`: test offline speech or neural TTS (`Gemini` / `OpenAI` shared key auto-reuse; Gemini 3.8 now reads verbatim text with zero spoken prompt prefix) + `Test Voice` inline latency/fallback readout.
7. Open `MurMur Reader > Check for Updates...`: confirm `Mode` displays `Local Git build` and `Version` displays `0.48.0 (build 48)`. Open `Settings > General > Updates` and verify `Update signing` shows green `已开启` (or click **`开启升级免密保护`** once if upgrading from an older ad-hoc build).

## Privacy Rules

- Do not send API keys back to the project owner.
- Enter API keys only in MurMur Reader Settings; the app stores them in macOS Keychain.
- Do not paste `.env`, Keychain values, account pages, private documents, or sensitive screenshots into feedback.
- If using an agent, instruct it not to read or print secrets.

## Agent Prompt

Use this with Claude Code, Codex, Antigravity, Cursor, or another local coding agent:

```text
You are helping me install and test MurMur Reader (0.48.0) as a private macOS friend beta.

Repo:
https://github.com/potatodoooog-debug/native-speaker-reader

Please:
1. Read README.md ("Quick Install (For Friends & AI Agents)") and Docs/technical-tester-quickstart.md.
2. Check `swift --version` (confirm Swift 6.0+ / Xcode Command Line Tools; if missing, guide me to run `xcode-select --install` and wait).
3. Clone the repo to `~/MurMurReader` (do NOT use `/tmp`, `~/Desktop`, `~/Documents`, or `~/Downloads`).
4. Do NOT read, print, log, or expose any API key, .env value, Keychain item, account page, private document, or sensitive screenshot.
5. Run:
   cd ~/MurMurReader
   Scripts/setup-local-codesign.sh
   NSR_CREATE_DESKTOP_ALIAS=1 Scripts/package-macos-app.sh
   open "dist/MurMur Reader.app"
   (Do NOT run `verify-round.sh` or other `node`-dependent checks unless I explicitly ask, do NOT copy `.app` to `~/Applications` or `/Applications`, and do NOT modify tracked repo files.)
6. Help me test the 0.48.0 loop: Bookshelf & Demo Article, floating pill (`Explain ⌘↩`, `Listen`, `Copy`), `⌥⌘L` / `Esc` speech stop, collapsible sidebars (`⌘\` / `⌥⌘\`) & `Pure Reader (⇧⌘R)` / unified `Layout` menu, `追问笔记`, `★ N` sidebar favorites & `← Current`, `Aa` typography, `Settings (⌘,)` (`Models | Voice | General`, `Models ▾` / `Sync`, `Test & Activate`, `Test Voice`, `Update signing`), my own text/screenshot/PDF, and `Check for Updates...` (`Local Git build`).
7. Summarize feedback using the Feedback Format (including the Next-Milestone Vote) in `Docs/technical-tester-quickstart.md`.
```

## Feedback Format

```text
Environment:
- Mac model / chip:
- macOS version:
- Installed via AI Agent or Terminal:
- App version shown (`Check for Updates...` / `Settings > General`):
- Update mode shown (`Local Git build` vs `Standalone app`):

Settings > Models / Voice:
- Was provider setup clear?
- Did `Test & Activate` and `Models ▾` / `Sync` work?
- Did `Voice` / `Test Voice` (offline or shared-key neural TTS) work?
- If not, what visible diagnostic or fallback appeared?

Reading loop (`0.48.0`):
- Bookshelf & Demo (`Load Demo Article`):
- Floating pill (`Explain ⌘↩`, `Listen`, `Copy`):
- Study note & `追问笔记`:
- `★ N` sidebar favorites & `← Current`:
- Own text / screenshot / PDF (`Page X / N`, zoom, `Outline`):

UI/interaction:
- Confusing:
- Crowded:
- Too technical:
- Trust/safety concerns:
- Polish suggestions:

Next-Milestone Vote (pick 1–2 that would improve your daily reading most):
- [ ] Lighter import: paste screenshot directly from clipboard, import web article URL, or EPUB books
- [ ] Better retention & review: persistent in-text highlights, flashcard review mode, or Markdown/Anki export
- [ ] Faster reading & navigation: streaming Explain output, in-document Find (⌘F), or exact PDF page highlight jump
- [ ] Other:

Other:
- Performance / bugs:
- Screenshots attached? Confirm no secrets/private text:
```

## Owner Notes

GitHub + AI Agent / CLI local build (`~/MurMurReader` + Desktop symlink) is the primary friend beta route because it avoids Gatekeeper quarantine blocks and preserves built-in `Update & Relaunch`.

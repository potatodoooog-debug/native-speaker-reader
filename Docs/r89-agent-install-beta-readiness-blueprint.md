# R89 Friend Beta & Agent-Install Readiness — Zero-Ambiguity Implementation Blueprint

- **Round**: R89 (`r89-agent-install-beta-readiness`)
- **App Version Target**: Unchanged at `0.46.0` build `46` (**zero Swift source edits, zero script edits, zero binary rebuild required**)
- **Purpose**: Upgrade MurMur Reader's GitHub entry point, agent instruction files, and friend-beta docs from the stale `0.40.0` (R80–R81) manual-zip era to `0.46.0` (R88) so both technical and non-technical friends can hand the GitHub URL directly to their own AI Agent for a foolproof local install while preserving built-in `Update & Relaunch` auto-updates, and collect structured feedback (including a next-milestone vote) to guide R90.
- **Locked Product & Scope Decisions (from `/grill-me` + `/plan` approval)**:
  1. **Zero-Code / Zero-Script Boundary**: Do **NOT** modify anything under `Sources/`, `Scripts/`, `Docs/dashboard.html`, or `Docs/assets/`. Specifically, keep `Scripts/package-macos-app.sh` strictly untouched (do NOT alter `NSR_INSTALL_TO_APPLICATIONS=1` from `cp -R` to `ln -s`, because macOS Spotlight/Launchpad indexes POSIX `.app` symlinks inconsistently and the copy flag preserves standalone-release testing semantics).
  2. **External Install-Agent Guardrails in `CLAUDE.md` & `AGENTS.md`**: Prepend a concise 3-line top-of-file routing notice to both `CLAUDE.md` and `AGENTS.md` instructing install/test-only agents to follow only `README.md`'s Quick Install section and `Docs/technical-tester-quickstart.md`, and **never** edit tracked files, run `git commit`/`git push`, or write to `~/.claude/CLAUDE.md`.
  3. **Safe Persistent Non-iCloud Clone Path (`~/MurMurReader`)**: Explicitly instruct external agents to clone into `~/MurMurReader` — **never** `/tmp` (wiped on reboot) and **never** `~/Desktop`, `~/Documents`, or `~/Downloads` (avoids iCloud `.build/` sync bloat, FileProvider `fpfs#P` codesign issues, and macOS TCC permission popups during `Update & Relaunch`).
  4. **Auto-Update Preservation**: Make `NSR_CREATE_DESKTOP_ALIAS=1 Scripts/package-macos-app.sh` + `open "dist/MurMur Reader.app"` the sole recommended install path (requiring only Xcode Command Line Tools / Swift 6.0, **no `node` dependency**), and explicitly warn against copying `.app` into `~/Applications` or `/Applications` (which detaches from `<repo>/dist/` and switches `AppUpdateEnvironment.detect` to `.standaloneRelease`).
  5. **Non-Programmer First-Run Clarity & Expectation Management**:
     - Clarify that locally compiled `.app` bundles carry **no `com.apple.quarantine`** (no Gatekeeper "unidentified developer" block, unlike downloaded zips).
     - Include a concise 3-line plain-Chinese **API Key & Voice Cheat Sheet** (domestic direct options: DeepSeek / Qwen / Kimi; OpenAI or Gemini keys are automatically reused by neural `Voice`; free offline voice works out of the box).
     - Explain two normal local-update expectations: (a) after `Update & Relaunch` re-signs the local binary, macOS Keychain may ask once for `Always Allow`; (b) if a user's GitHub proxy only lives in shell `~/.zshrc` and GUI `Check for Updates...` times out, use `Copy Command` in the update dialog or run `Scripts/update-local.sh` in Terminal.
  6. **Full-Loop `0.46.0` Feedback + Next-Milestone Vote**: Align all beta checklists to `0.46.0` UI (`Bookshelf (⌘0)`, `Aa` typography, floating pill `Explain ⌘↩` / `Listen` / `Copy`, `Settings (⌘,)` `Models | Voice | General`, `Test & Activate`, `Models ▾` / `Sync`, `Voice` `Test Voice`, `追问笔记`, collapsible `★ N` sidebar favorites, `← Current`, `Check for Updates...` → `Update & Relaunch`) and add a 1-question vote probing which next capability matters most for R90.
- **Out of Scope (Do NOT do in R89)**:
  - Modifying any `.swift` file, `Package.swift`, `Scripts/*.sh`, `Docs/dashboard.html`, `Docs/assets/*`, or historical `Docs/r82–r88-*-blueprint.md` files.
  - Rewriting historical round entries (`R88` and earlier) in `Docs/maintenance-log.md`.
  - Creating a new `.zip` release package or touching Keychain / Application Support / user data.
  - Writing any API keys, tokens, secrets, or hardcoded macOS user home directory paths into tracked files.

---

## 1. Exact File Change List

### Modified Tracked Documentation Files (8 files)
1. `CLAUDE.md` — Prepend 3-line Install/Test Agent guard at line 1; keep lines 1–41 intact below.
2. `AGENTS.md` — Prepend matching 3-line Install/Test Agent guard at line 1; keep all maintainer rules intact below.
3. `README.md` — Add top-level `## Quick Install (For Friends & AI Agents)` section and resolve 5 stale internal contradictions (`0.40.0` zip, deferred automatic updates, OpenAI-only Explain, personal machine Xcode CLT note, scroll-offset memory note) + clearly separate `NSR_INSTALL_TO_APPLICATIONS=1` as a standalone copy that disables local Git auto-updates.
4. `Docs/technical-tester-quickstart.md` — Upgrade to `0.46.0` build `46` for both technical and non-technical friends using AI Agents or CLI, remove mandatory `verify-round.sh` (`node`) gate from install fast path, update `What To Test` / `Agent Prompt` / `Feedback Format` to `0.46.0` UI & built-in `Update & Relaunch`, and append the 1-question Next-Milestone Vote.
5. `Docs/friend-beta-test-guide.md` — Align to `0.46.0` build `46`, make GitHub + AI Agent install (`~/MurMurReader`) the primary route (demoting manual zip to un-notarized emergency fallback, removing `0.40.0-friend-beta.1` zip commands), update UI labels and post-update Keychain/proxy expectations, and include the Next-Milestone Vote prompt.
6. `Docs/friend-beta-handoff-message.md` — Rewrite Chinese & English copy-paste messages for `0.46.0` with a direct-to-Agent install prompt (`~/MurMurReader`, Desktop symlink, no copy to Applications, no repo edits), 3-line API Key & Voice cheat sheet, concise test highlights, next-feature vote ask, and privacy rules; remove the `0.40.0-friend-beta.1` zip attachment section.
7. `Docs/manual-app-smoke-test.md` — Update **only** `## Friend Beta Handoff Check` (lines 54–71), `## Technical Tester Quickstart Check` (lines 72–83), and the stale R81 note at line 284 to match `0.46.0` Agent-install + `Update & Relaunch` flow. Leave verified feature sections untouched.
8. `STATE.md` & `Docs/maintenance-log.md` — Standard `LOOP.md` lightweight round memory closure for R89 (`r89-agent-install-beta-readiness`, version still `0.46.0` build `46`). (Total: 9 tracked markdown files including `STATE.md` and `Docs/maintenance-log.md`.)

### Deleted Untracked Local Artifact (1 file)
- `dist/MurMur Reader-0.40.0-friend-beta.1-macos-arm64.zip` — Remove stale June `0.40.0` zip while leaving `dist/MurMur Reader.app` (`0.46.0` build `46`) untouched.

---

## 2. Exact Content Specifications

### File 1: `CLAUDE.md`
Insert the following block at the very top (above `# CLAUDE.md`), leaving all existing content intact:

```markdown
> **Install / Test Agents (Read First)**: If the user asked you to install, launch, or test MurMur Reader on their Mac (not develop this repo), follow only the `Quick Install (For Friends & AI Agents)` section in `README.md` and `Docs/technical-tester-quickstart.md`. Do **not** modify tracked repository files, run `git commit`/`git push`, or edit `~/.claude/CLAUDE.md`.

```

### File 2: `AGENTS.md`
Insert the following block at the very top (above `# AGENTS.md`), leaving all existing content intact:

```markdown
> **Install / Test Agents (Read First)**: If the user asked you to install, launch, or test MurMur Reader on their Mac (not develop this repo), follow only the `Quick Install (For Friends & AI Agents)` section in `README.md` and `Docs/technical-tester-quickstart.md`. Do **not** modify tracked repository files or run `git commit`/`git push` (tracked edits pause built-in `Update & Relaunch`).

```

### File 3: `README.md`
1. **Insert `## Quick Install (For Friends & AI Agents)`** right after line 5 (`Display name: ...`) and before `## Current Platform Status`. Include:
   - **Target**: `macOS 14+` on `Apple Silicon` with `Swift 6.0+` (Xcode Command Line Tools).
   - **Pre-check for AI Agents**: verify `swift --version` reports Swift 6.0+; if missing or older, guide the user to install/update Xcode Command Line Tools (`xcode-select --install`) and wait for completion before building.
   - **Exact Commands** (no `node` or `verify-round.sh` required):
     ```sh
     git clone https://github.com/potatodoooog-debug/native-speaker-reader.git ~/MurMurReader
     cd ~/MurMurReader
     NSR_CREATE_DESKTOP_ALIAS=1 Scripts/package-macos-app.sh
     open "dist/MurMur Reader.app"
     ```
   - **Mandatory Install Guardrails (to keep one-click auto-updates working)**:
     - Clone to a persistent non-iCloud path like `~/MurMurReader` — **do NOT** clone into `/tmp` (deleted on reboot) or iCloud-synced `~/Desktop` / `~/Documents` / `~/Downloads` (causes `.build/` iCloud sync bloat, FileProvider codesign errors, and macOS folder permission prompts during updates).
     - Keep launching from `~/Desktop/MurMur Reader` (symlink) or `~/MurMurReader/dist/MurMur Reader.app` — **do NOT** copy `.app` into `~/Applications` or `/Applications` (detaching from `<repo>/dist/` disables built-in `Update & Relaunch`).
     - **Do NOT** edit tracked repository files (dirty working trees intentionally pause automatic updates).
   - **Future Updates & Expectations**:
     - Click `MurMur Reader > Check for Updates...` → `Update & Relaunch` (or `Settings > General > Updates`).
     - Because the app is compiled locally on your Mac, it has no macOS quarantine flag (no Gatekeeper "unidentified developer" block).
     - After `Update & Relaunch` rebuilds the local binary, macOS Keychain may occasionally prompt once — click **`Always Allow`** (`始终允许`).
     - If your GitHub proxy only lives in Terminal shell config (`~/.zshrc`) and the GUI update check times out, click **`Copy Command`** in the update window or run `cd ~/MurMurReader && Scripts/update-local.sh`.
   - **3-Line First-Run API Key & Voice Tip (Chinese + concise English)**:
     - **国内直连省心选**：`Settings (⌘,) > Models` 推荐 `DeepSeek`、`Qwen / Bailian` 或 `Kimi / Moonshot`（默认选中 `China` 节点，填 Key 点 `Test & Activate` 即可）。
     - **朗读语音（`Voice`）独立于精讲**：开箱自带免费离线英文朗读；如果你在 `Models` 里配过 `Gemini` 或 `OpenAI` 的 Key，`Voice` 会自动复用同一把 Key 开启自然神经朗读，无需重复填写。
     - **隐私边界**：API Key 仅保存在本机 macOS Keychain，不会写入代码仓库或 App 包内。
2. **Fix 5 stale contradictions in existing `README.md` sections**:
   - **`## Current Platform Status`** (lines 7–19):
     - Keep `0.46.0` build `46` and `macOS 14+ on Apple Silicon`.
     - Replace lines 14–17: state friend beta primary path is GitHub + AI Agent / CLI install (`Docs/technical-tester-quickstart.md`, `Docs/friend-beta-test-guide.md`, `Docs/friend-beta-handoff-message.md`) with built-in local Git `Update & Relaunch`; remove `MurMur Reader-0.40.0-friend-beta.1-macos-arm64.zip`; state that Developer ID signing, notarization, DMG/Sparkle public release distribution, Intel Mac validation, and Mac App Store distribution are still deferred.
   - **`## MVP`** (line 29):
     - Change `"Send only the selection plus nearby context to OpenAI for Chinese explanations."` → `"Send only the selection plus nearby context to your configured AI provider (OpenAI, DeepSeek, Gemini, Anthropic, Kimi, Qwen, GLM, MiniMax, OpenRouter, SiliconFlow, or Custom) for structured Chinese explanations."`
   - **`## Run and Verify`** (lines 85–121):
     - Clearly present `NSR_CREATE_DESKTOP_ALIAS=1 Scripts/package-macos-app.sh` as the recommended local launcher (preserves `Update & Relaunch`).
     - Move `NSR_INSTALL_TO_APPLICATIONS=1 Scripts/package-macos-app.sh` into a brief note warning that it copies a standalone `.app` into `~/Applications` and therefore switches the app out of `Local Git build` auto-update mode.
     - Remove the stale personal machine sentence on line 120 (`The current machine has Command Line Tools...`).
   - **`## Reading State Memory`** (lines 122–127):
     - Update to accurately state: remembers last selected document across relaunch, restores per-document scroll position for Text/Screenshot documents, and remembers the last visible page for PDFs (without restoring stale active text selections).

### File 4: `Docs/technical-tester-quickstart.md`
Upgrade completely to `0.46.0` build `46`:
- **Title / Intro**: Clarify this is the primary install & test guide for **both technical and non-technical friends** using an AI Agent (Claude Code, Codex, Antigravity, Cursor) or Terminal.
- **Scope**: `0.46.0` build `46`, macOS 14+ Apple Silicon, Swift 6.0+ (Xcode CLT), built-in local Git `Update & Relaunch` supported; public notarized DMG / iOS / Intel Mac / Windows still deferred.
- **Fast Path**:
  ```sh
  swift --version   # Confirm Swift 6.0+ (if missing, run: xcode-select --install)
  git clone https://github.com/potatodoooog-debug/native-speaker-reader.git ~/MurMurReader
  cd ~/MurMurReader
  NSR_CREATE_DESKTOP_ALIAS=1 Scripts/package-macos-app.sh
  open "dist/MurMur Reader.app"
  ```
  - Explicitly note: keep the repo at `~/MurMurReader` (not `/tmp`, `~/Desktop`, or `~/Documents`), do NOT copy `.app` to `~/Applications`, and do NOT edit tracked files.
  - Mention `Scripts/verify-round.sh --no-ai-validation` only under an **Optional Developer Check** note (explicitly noting it requires `node` to lint `Docs/dashboard.html`, so testers don't need it to install and run the app).
- **Updating Later**:
  - Open `MurMur Reader > Check for Updates...` (or `Settings > General > Updates`) and click `Update & Relaunch`.
  - Note one-time Keychain `Always Allow` prompt after local rebuild, and `Copy Command` / `Scripts/update-local.sh` fallback if GitHub requires a Terminal proxy.
- **What To Test (Full `0.46.0` Loop)**:
  1. Launch from `~/Desktop/MurMur Reader`: confirm empty Bookshelf opens cleanly → click `Load Demo Article`.
  2. Select a sentence in Reader: confirm floating pill (`Explain ⌘↩`, `Listen`, `Copy`) appears cleanly → trigger `Explain ⌘↩` → test `Listen` (offline speech) and `Copy`.
  3. On the study note: test Favorite (`★`), interactive `可复用表达` phrase chips, and `追问笔记` (`Ask a follow-up...` + Chinese quick chips).
  4. Reopen the favorite from the left Library sidebar's collapsible `★ N` pill and return with `← Current` (also check `Bookshelf (⌘0)` covers/search/drag-and-drop and Reader `Aa` typography / warm paper).
  5. Open `Settings (⌘,)` (`Models | Voice | General`): pick a provider (e.g., `DeepSeek` / `Qwen` / `Kimi` / `Gemini` / `OpenAI` / `Anthropic`), paste your own key if comfortable, test `Models ▾` / `Sync` and `Test & Activate`, then try explaining your own text, screenshot, or PDF (`Page X / N`, zoom, `Outline`).
  6. In `Settings > Voice`: test offline speech or neural TTS (`Gemini` / `OpenAI` shared key auto-reuse) + `Test Voice` inline latency/fallback readout.
  7. Open `MurMur Reader > Check for Updates...`: confirm `Mode` displays `Local Git build` and `Version` displays `0.46.0 (build 46)`.
- **Privacy Rules**: Keep all existing strict secret/privacy protections intact.
- **Agent Prompt**: Update to reference `~/MurMurReader`, `swift --version`, `NSR_CREATE_DESKTOP_ALIAS=1 Scripts/package-macos-app.sh`, no copying to `~/Applications`, no modifying repo files, no running `node`-dependent checks unless asked, and testing the `0.46.0` loop.
- **Feedback Format**: Update fields to `0.46.0` (`Settings > Models / Voice`, `Test & Activate`, floating pill `Explain ⌘↩`, `Listen`, `追问笔记`, `Bookshelf`, `★ N` sidebar & `← Current`, `Check for Updates...` mode) AND add:
  ```text
  Next-Milestone Vote (pick 1–2 that would improve your daily reading most):
  - [ ] Lighter import: paste screenshot directly from clipboard, import web article URL, or EPUB books
  - [ ] Better retention & review: persistent in-text highlights, flashcard review mode, or Markdown/Anki export
  - [ ] Faster reading & navigation: streaming Explain output, in-document Find (⌘F), or exact PDF page highlight jump
  - [ ] Other:
  ```

### File 5: `Docs/friend-beta-test-guide.md`
- Update scope & version to `0.46.0` build `46`, targeting trusted macOS friends (both technical and non-technical with an AI Agent).
- Replace manual zip instructions with the GitHub + AI Agent install flow (`~/MurMurReader`, `NSR_CREATE_DESKTOP_ALIAS=1`, no Gatekeeper quarantine on local builds, built-in `Update & Relaunch`, Keychain `Always Allow` note, `Copy Command` proxy fallback). Keep a 2-line note that manual `.zip` sharing is only an un-notarized emergency fallback (remove the `0.40.0-friend-beta.1` zip `ditto` commands).
- Update `First-Run Reading Loop`, `Live Provider Setup`, `Text Or PDF Test`, and `What Feedback To Collect` to match `0.46.0` UI (`Bookshelf`, `Explain ⌘↩`, `Models | Voice | General`, `Test & Activate`, `Voice`, `追问笔记`, `← Current`, `Update & Relaunch`) + the 3-line API Key & Voice cheat sheet + the Next-Milestone Vote prompt.

### File 6: `Docs/friend-beta-handoff-message.md`
- Rewrite both **Chinese Version** (put Chinese first or keep both clean and parallel) and **English Version** for `0.46.0`:
  - Short friendly intro explaining it's a `macOS 14+ Apple Silicon` private beta with built-in one-click `Update & Relaunch`.
  - **One copy-paste Agent Install Prompt** friends can directly forward to Claude Code / Codex / Antigravity / Cursor:
    - Read `https://github.com/potatodoooog-debug/native-speaker-reader` (`Quick Install` in `README.md`);
    - Check `swift --version` (Swift 6.0+ / Xcode CLT);
    - Clone to `~/MurMurReader` (not `/tmp` or `~/Desktop`/`~/Documents`);
    - Run `NSR_CREATE_DESKTOP_ALIAS=1 Scripts/package-macos-app.sh` and open `dist/MurMur Reader.app`;
    - Do NOT copy `.app` to `~/Applications` or `/Applications`, do NOT edit repo files, do NOT read/print any API keys or secrets.
  - **3-Line API Key & Voice Quick Tip** (DeepSeek/Qwen/Kimi for direct domestic access; Gemini/OpenAI keys auto-shared with `Voice`; free offline voice built in).
  - **5 Quick Things to Try** (Demo + floating pill `Explain ⌘↩`/`Listen`, `追问笔记` & `★ N` favorites, `Bookshelf (⌘0)` & `Aa` reading look, `Settings (⌘,)` `Test & Activate` + own text/PDF/screenshot, `Check for Updates...` → `Local Git build`) + **1-line Next-Milestone Vote** (进书方式 vs 复习回顾 vs 阅读速度) + **Privacy reminder** + **Post-update Keychain `Always Allow` note**.
  - Remove the stale `Suggested attachment: MurMur Reader-0.40.0-friend-beta.1-macos-arm64.zip` footer.

### File 7: `Docs/manual-app-smoke-test.md`
Update **only** these 3 narrow locations (keep all other sections untouched):
1. `## Friend Beta Handoff Check` (lines 54–71): update to verify `0.46.0` Agent-install primary path (`README.md` Quick Install, `Docs/friend-beta-test-guide.md`, `Docs/friend-beta-handoff-message.md`), `Local Git build` updater expectations, `Test & Activate`, and secret-free boundaries.
2. `## Technical Tester Quickstart Check` (lines 72–83): update to verify `~/MurMurReader` clone path, `Swift 6.0` check, `NSR_CREATE_DESKTOP_ALIAS=1 Scripts/package-macos-app.sh` (without mandatory `node`-dependent `verify-round.sh`), no-copy-to-Applications guardrail, privacy rules, and Next-Milestone Vote in the feedback format.
3. Line 284 stale note: remove or update the old R81 note (`Latest local note: R81 adds...`) to reflect R89 (`Latest local note: R89 upgrades README Quick Install and friend beta docs to 0.46.0 for AI-Agent local installation and built-in Update & Relaunch.`).

### File 8 & 9: `STATE.md` and `Docs/maintenance-log.md`
- **`STATE.md`**:
  - Update `Last updated: 2026-12-16`.
  - Update `Latest round`: `R89 Friend Beta & Agent-Install Readiness` (concise summary of zero-code entry cleanup, `CLAUDE.md`/`AGENTS.md` external-agent guardrails, `README.md` `~/MurMurReader` Quick Install + 3-line key/voice cheat sheet, 3 beta docs & smoke-test handoff synced to `0.46.0` with Next-Milestone Vote, and stale `0.40.0` zip removal; app version unchanged at `0.46.0` build `46`).
  - Update `Latest tag target`: `r89-agent-install-beta-readiness` (previous: `r88-settings-voice-clarity-review`, `r88-settings-voice-clarity`).
  - Update `Technical tester entry path` line: remove stale `0.40.0-friend-beta.1` zip fallback reference and point to `README.md` `Quick Install` + `Docs/technical-tester-quickstart.md` + `Docs/friend-beta-handoff-message.md`.
  - Update `Next Candidate Tasks`: (1) owner double-click verification of `0.46.0` + send GitHub/Agent handoff message to friends; (2) collect 1–2 weeks of real reading & friend feedback (including Next-Milestone Vote) to select R90 (Retention/Review loop vs. Ingestion/Reading ergonomics vs. Packaging/Cross-platform); refresh `Docs/dashboard.html` on the next visual milestone.
- **`Docs/maintenance-log.md`**:
  - Prepend `## R89 - Friend Beta & Agent-Install Readiness` (`Date: 2026-12-16`, `Tag: r89-agent-install-beta-readiness`) with concise `Purpose`, `Implemented`, `User value`, `Verification`, and `Reusable lesson` (always guard `CLAUDE.md`/`AGENTS.md` against external install agents, specify a persistent non-iCloud clone path like `~/MurMurReader`, and document auto-update path invariants upfront).

### Untracked Local Cleanup
- Delete `dist/MurMur Reader-0.40.0-friend-beta.1-macos-arm64.zip`.
- Verify `dist/MurMur Reader.app` (`0.46.0` build `46`) is untouched and still passes `codesign --verify --deep --strict`.

---

## 3. Single-Batch Execution & Verification Plan (Hydrogen Medium)

Because R89 is a zero-code documentation & hygiene batch, execute cleanly in **1 single batch**:

1. Apply all edits across the 9 tracked markdown files (`CLAUDE.md`, `AGENTS.md`, `README.md`, `Docs/technical-tester-quickstart.md`, `Docs/friend-beta-test-guide.md`, `Docs/friend-beta-handoff-message.md`, `Docs/manual-app-smoke-test.md`, `STATE.md`, `Docs/maintenance-log.md`).
2. Remove the stale untracked zip:
   ```sh
   rm -f "dist/MurMur Reader-0.40.0-friend-beta.1-macos-arm64.zip"
   ```
3. Run full verification and doc-hygiene audits:
   ```sh
   Scripts/verify-round.sh --no-ai-validation
   git diff --check
   git status --short
   ```
   Verify all assertions below return clean / expected results:
   ```sh
   # 1. Confirm ZERO changes under Sources/ or Scripts/
   git diff --name-only

   # 2. Confirm zero stale 0.40.0 beta labels in updated entry & beta docs
   ! grep -rn "0\.40\.0-friend-beta\|Check Connection\|Explain Selection\|Back to Current" \
     README.md CLAUDE.md AGENTS.md STATE.md \
     Docs/technical-tester-quickstart.md Docs/friend-beta-test-guide.md Docs/friend-beta-handoff-message.md

   # 3. Confirm zero hardcoded local macOS user home paths in modified tracked docs
   ! grep -rnE "/Users/[A-Za-z0-9._-]+" \
     README.md CLAUDE.md AGENTS.md STATE.md \
     Docs/technical-tester-quickstart.md Docs/friend-beta-test-guide.md Docs/friend-beta-handoff-message.md \
     Docs/manual-app-smoke-test.md Docs/maintenance-log.md

   # 4. Confirm stale zip is gone and existing 0.46.0 app bundle remains intact & signed
   ls -la dist/
   codesign --verify --deep --strict "dist/MurMur Reader.app"
   /usr/libexec/PlistBuddy -c "Print :CFBundleShortVersionString" -c "Print :CFBundleVersion" "dist/MurMur Reader.app/Contents/Info.plist"
   ```
4. Commit, tag, and push to GitHub:
   ```sh
   git add CLAUDE.md AGENTS.md README.md STATE.md \
     Docs/technical-tester-quickstart.md Docs/friend-beta-test-guide.md \
     Docs/friend-beta-handoff-message.md Docs/manual-app-smoke-test.md \
     Docs/maintenance-log.md
   git commit -m "R89: Upgrade README Quick Install and friend beta docs for 0.46.0 AI-Agent setup"
   git tag r89-agent-install-beta-readiness
   git push origin main --tags
   ```

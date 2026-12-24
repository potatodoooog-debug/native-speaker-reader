# Friend Beta Handoff Message

Copy and send the Chinese or English message below to invite friends to install and test MurMur Reader (`0.48.0` build `48`).

## Chinese Version

```text
我做了一个 macOS 英文精读工具 MurMur Reader（0.48.0 private beta），想请你帮我真实用一用、挑挑毛病。
它只支持 macOS 14+ Apple Silicon（M 系列芯片），装好后自带一键「Update & Relaunch」更新，后面我发新版本你直接在 App 里点更新就行。

【最省事安装方法：直接把下面整段话发给你的 AI 助手（Claude Code / Codex / Antigravity / Cursor）】

请帮我在本机安装并启动 MurMur Reader（0.48.0 内测版）：
1. 读取 https://github.com/potatodoooog-debug/native-speaker-reader 的 README.md（看 "Quick Install (For Friends & AI Agents)" 这一节）。
2. 先检查 `swift --version`（需要 Swift 6.0+ / Xcode Command Line Tools；如果未安装，指导我运行 `xcode-select --install` 并等安装完成）。
3. 把仓库克隆到 `~/MurMurReader`（不要放进 /tmp、~/Desktop、~/Documents 或 ~/Downloads）。
4. 运行 `cd ~/MurMurReader && Scripts/setup-local-codesign.sh && NSR_CREATE_DESKTOP_ALIAS=1 Scripts/package-macos-app.sh`，然后打开 `dist/MurMur Reader.app`（脚本会在本机钥匙串生成固定签名证书，后续更新不再反复弹钥匙串密码框）。
5. 严格遵守：不要把 .app 复制到 ~/Applications 或 /Applications（会破坏一键自动更新）；不要修改仓库里任何文件；不要读取或打印任何 API Key 或隐私文件。

【3 行 API Key & 朗读小抄】
- 国内直连省心选：`Settings (⌘,) > Models` 推荐 DeepSeek、Qwen / Bailian 或 Kimi / Moonshot（默认就是 China 节点，填 Key 点 `Test & Activate` 即可）。
- 朗读语音（`Voice`）独立于精讲：自带免费离线英文朗读；如果在 `Models` 里配过 Gemini 或 OpenAI 的 Key，`Voice` 会自动复用开启自然神经朗读，不用重复填。
- 隐私边界：API Key 只存在你本机的 macOS Keychain 里，不会写入仓库或 App 包；截图反馈请避开 Key 和私人文档。

【5 个值得重点体验的功能】
1. 桌面打开 `MurMur Reader` → 点 `Load Demo Article` → 选中句子弹出悬浮条（`Explain ⌘↩`、`Listen`、`Copy`）。
2. 精讲笔记底部的 `追问笔记`（点输入框弹出中文快捷追问）和左侧栏可折叠 `★ N` 收藏树 + `← Current` 一键回到当前笔记。
3. 顶部 `Bookshelf (⌘0)` 书架、可一键收起的左右侧栏（`⌘\` / `⌥⌘\` / `Pure Reader ⇧⌘R` 与合并后的 `Layout` 菜单，支持 720pt 半屏）和 `Aa` 排版 / `Warm Paper` 纸张模式；朗读支持 `⌥⌘L` 播报、`Esc` 秒停，Gemini 朗读已修复前缀直出原文。
4. `Settings (⌘,)`（`Models | Voice | General`）：试一下 `Test & Activate`、`Test Voice`，再用你自己的文章、英文截图或 PDF 试一次精讲。
5. 菜单栏 `MurMur Reader > Check for Updates...`：确认显示 `Local Git build` 和 `0.48.0 (build 48)`；如果是老版本升上来的，到 `Settings (⌘,) > General > Updates` 点一次 **`开启升级免密保护`**，以后 `Update & Relaunch` 就不再反复弹钥匙串密码框啦（首次解锁 Keychain 记得点弹窗最左侧「始终允许 / Always Allow」）。

【最后投个票（选 1–2 个最能提升你日常阅读体验的方向）】
1) 更轻量的进书：剪贴板直接粘贴截图、网页链接一键导入、或支持 EPUB
2) 更好的沉淀复习：文内持久高亮划线、闪卡复习模式、或导出 Markdown / Anki
3) 更快的阅读体验：精讲流式输出、文内搜索（⌘F）、或 PDF 精确跳回页内高亮
4) 其他想法：欢迎直接告诉我
```

## English Version

```text
I have a macOS private beta of my English reading assistant MurMur Reader (0.48.0 build 48) ready and would love your honest feedback.

Scope:
- macOS 14+ on Apple Silicon (M-series Mac).
- Built locally from GitHub (no Gatekeeper quarantine block) with built-in one-click `Update & Relaunch`.

Fastest install — paste this prompt directly to your AI Agent (Claude Code / Codex / Antigravity / Cursor):

  Please install and launch MurMur Reader (0.48.0 private beta) on my Mac:
  1. Read https://github.com/potatodoooog-debug/native-speaker-reader (`README.md` -> "Quick Install (For Friends & AI Agents)").
  2. Run `swift --version` to verify Swift 6.0+ (Xcode Command Line Tools); if missing, guide me to run `xcode-select --install` and wait.
  3. Clone to `~/MurMurReader` (do NOT use `/tmp`, `~/Desktop`, `~/Documents`, or `~/Downloads`).
  4. Run `cd ~/MurMurReader && Scripts/setup-local-codesign.sh && NSR_CREATE_DESKTOP_ALIAS=1 Scripts/package-macos-app.sh` and open `dist/MurMur Reader.app` (creates a persistent local signing identity so future updates keep Keychain access seamlessly).
  5. Guardrails: do NOT copy `.app` into `~/Applications` or `/Applications` (breaks built-in auto-updates), do NOT modify tracked repo files, and do NOT read or print any API keys or secrets.

3-Line API Key & Voice Quick Tip:
- Easy China-direct options in `Settings (⌘,) > Models`: DeepSeek, Qwen / Bailian, or Kimi / Moonshot (`China` region selected by default; paste key -> `Test & Activate`).
- `Voice` is independent of `Models`: free offline English speech works out of the box, and any `Gemini` or `OpenAI` key saved in `Models` is automatically reused for neural `Voice`.
- Privacy: API keys stay strictly in your macOS Keychain. Never share keys or screenshots containing secrets or private reading text.

5 Quick Things to Try:
1. Launch from Desktop `MurMur Reader` → `Load Demo Article` → select a sentence to test the floating pill (`Explain ⌘↩`, `Listen`, `Copy`).
2. Try `追问笔记` at the bottom of the study note, star (`★`) notes, reopen from the collapsible `★ N` sidebar, and return with `← Current`.
3. Check `Bookshelf (⌘0)`, collapsible left/right sidebars (`⌘\` / `⌥⌘\`, `Pure Reader ⇧⌘R`, unified `Layout` menu down to 720pt half-screen), `Aa` typography / `Warm Paper`, plus `⌥⌘L` listen and `Esc` stop (with clean verbatim Gemini TTS).
4. Open `Settings (⌘,)` (`Models | Voice | General`), test `Test & Activate` and `Test Voice`, then explain your own text, screenshot, or PDF (`Page X / N`, zoom, `Outline`).
5. Open `MurMur Reader > Check for Updates...` and verify it shows `Local Git build` (`0.48.0 (build 48)`). If upgrading from an older ad-hoc build, click **`开启升级免密保护`** once in `Settings (⌘,) > General > Updates` so future `Update & Relaunch` rebuilds keep Keychain access seamlessly (click `Always Allow` on the far left if macOS Keychain prompts once).

Quick Next-Milestone Vote (pick 1–2 that would help your daily reading most):
- [ ] Lighter import: clipboard screenshot paste, web article URL import, or EPUB books
- [ ] Better retention & review: persistent in-text highlights, flashcard review, or Markdown/Anki export
- [ ] Faster reading & navigation: streaming Explain output, in-document Find (⌘F), or exact PDF page highlight jump
- [ ] Other:
```

# Manual App Smoke Test

Use this checklist when you want to verify the real macOS app experience, not just command-line harnesses.

## Preflight

Run from the package root:

```sh
Scripts/verify-round.sh
```

This includes the local Explain quality baseline, so prompt or Preview-output regressions are caught before manual app testing.

For a full round-closing pass that also rebuilds the local app bundle and Desktop launcher:

```sh
Scripts/verify-round.sh --package
```

Start the app:

```sh
swift run NativeSpeakerApp
```

For a no-key demo path:

```sh
NSR_DEMO=1 swift run NativeSpeakerApp
```

Do not use `NSR_DEMO=1 open .build/.../NativeSpeakerApp`; `open` does not reliably pass the environment variable into the app process.

## App Bundle Launch Check

Expected purpose: verify the app can launch like ordinary local macOS software.

1. Run `Scripts/package-macos-app.sh`.
2. Confirm `dist/MurMur Reader.app` exists.
3. Confirm any old Desktop launcher named `Native Speaker Reader` that pointed to this project's old generated app is gone.
4. Run `open "dist/MurMur Reader.app"` or double-click the app in Finder.
5. Confirm the main window opens without Terminal.
6. Open Settings from the toolbar gear button and confirm provider settings are still available.
7. Confirm the app bundle does not contain any API key or local data. API keys stay in Keychain; non-secret settings and reading data stay in Application Support.

Optional local install checks:

- Run `NSR_INSTALL_TO_APPLICATIONS=1 Scripts/package-macos-app.sh` and confirm `~/Applications/MurMur Reader.app` opens.
- Run `NSR_CREATE_DESKTOP_ALIAS=1 Scripts/package-macos-app.sh` and confirm the Desktop launcher opens the generated app.

Pass criteria: the `.app` launches by double-click / `open`, shows the normal reader window, and does not require `swift run`.

## Friend Beta Handoff Check

Expected purpose: prepare trusted macOS friends (technical or non-technical with an AI Agent) to install and test `0.48.0` via GitHub without exposing secrets or breaking built-in `Update & Relaunch`.

1. Read `README.md` (`Quick Install`), `Docs/friend-beta-test-guide.md`, and `Docs/friend-beta-handoff-message.md`.
2. Confirm the tester target is macOS 14+ on Apple Silicon with Swift 6.0+ (Xcode Command Line Tools).
3. Confirm the handoff does not promise notarized public DMG distribution, Intel Mac, iOS/iPadOS, Windows, or Mac App Store yet, and clearly explains `Local Git build` updater expectations (keep repo at `~/MurMurReader`, do not copy `.app` to `~/Applications`, run `Scripts/setup-local-codesign.sh` or click `开启升级免密保护` in `Settings > General > Updates` for seamless post-update Keychain access, click `Always Allow` / `始终允许` on the far left if prompted, and use `Copy Command` / `Scripts/update-local.sh` if a shell proxy is needed).
4. Confirm `Scripts/verify-round.sh --no-ai-validation` passes locally before pushing docs to `origin/main`.
5. Confirm `dist/MurMur Reader.app` (`0.48.0` build `48`) does not include API keys, imported reading files, `.env` files, Keychain values, or Application Support data.
6. Confirm the handoff includes the 3-line API Key & Voice cheat sheet (domestic direct providers, `Gemini`/`OpenAI` key reuse for `Voice`, offline voice out of the box), `Test & Activate`, and secret-free screenshot/feedback reminders.
7. Confirm the handoff asks for structured feedback plus the Next-Milestone Vote for R90.

Pass criteria: the friend beta is scoped as private testing, not public release, and friends have a zero-quarantine GitHub + AI Agent install path that preserves `Update & Relaunch` without secrets.

## Technical Tester Quickstart Check

Expected purpose: support both technical and non-technical friends starting from GitHub with an AI Agent or Terminal.

1. Read `Docs/technical-tester-quickstart.md`.
2. Confirm the `~/MurMurReader` clone path, `swift --version` (Swift 6.0+) pre-check, `NSR_CREATE_DESKTOP_ALIAS=1 Scripts/package-macos-app.sh` (without mandatory `node`-dependent `verify-round.sh`), and `open "dist/MurMur Reader.app"` commands are present.
3. Confirm the no-copy-to-Applications and clean-working-tree guardrails are explicit so `Update & Relaunch` stays enabled.
4. Confirm the privacy rules and Agent Prompt instruct the tester/agent not to read, print, log, or expose API keys, `.env`, Keychain values, account pages, private documents, or sensitive screenshots.
5. Confirm the feedback format covers `0.48.0` UI (`Settings > Models / Voice / General`, `Update signing` / `开启升级免密保护`, `Keychain Locked` recovery if encountered, `Test & Activate`, floating pill `Explain ⌘↩`, `Listen`, `追问笔记`, `Bookshelf`, collapsible `sidebar.left` / `sidebar.right` + unified `Layout` menu, `★ N` & `← Current`, `Check for Updates...` mode) plus the Next-Milestone Vote.

Pass criteria: a tester (directly or via AI Agent) can install from GitHub, preserve `Update & Relaunch`, and return categorized `0.48.0` feedback + Next-Milestone Vote without secrets.

## Demo Path

Expected purpose: verify the learning loop without any OpenAI API key.

1. Launch demo mode.
2. Confirm the Library contains `Demo: Small Talk That Actually Works`.
3. Select one sentence in the Reader.
4. Confirm the Explain panel shows the selected text and AI mode is `Demo Mode` when no key is saved.
5. Click `Explain Selection`.
6. Confirm a structured explanation appears.
7. Confirm the result includes `中文精讲`, `语法解析`, `场景与语气`, `可复用表达`, and `自然表达提示`.
8. Confirm the explanation is focused on the selected text and does not summarize the whole article.
9. Confirm the Reader header shows `Selection ready` and the Explain selection card shows `Selection Ready`.
10. Confirm `Saved to History` appears above the result.
11. Confirm the newest History row is selected without duplicating the full explanation detail below the current result.
12. Click the History row to open `History Detail`, then click `Back to Current` to return to the current explanation.
13. Click the star button and confirm the item can be favorited.
14. Open the toolbar `Layout` menu and switch between `Reading Focus`, `Balanced`, `Review Mode`, and `Split Screen`.
15. Confirm the Reader and Explain columns resize in a useful way, then restart the app and confirm the selected layout is remembered.
16. In `Reading Focus`, confirm the Reader clearly feels dominant.
17. In `Review Mode`, confirm the Explain panel has enough room for explanation and History Detail review.
18. From `Split Screen`, switch directly back to `Reading Focus` and confirm the workspace visibly refreshes.
19. Click the leading `sidebar.left` toggle (or press `⌘\`) to collapse `Library` to zero width; confirm `Reader` absorbs the freed space cleanly without resetting scroll position while `Explain` stays steady.
20. Click the trailing `sidebar.right` toggle (or press `⌥⌘\`) to collapse `Explain`; confirm `Pure Reader` appears with zero stray dividers. Trigger `Explain ⌘↩` while `Explain` is collapsed and verify `Explain` auto-expands without reopening `Library`.
21. Open the unified `Layout` menu > `Workspace` > `Explain Focus` and confirm the Explain panel becomes the main workspace. If `History Detail` is open, confirm the saved explanation sits in a readable-width review column and no empty `No Selection` card or disabled `Explain Selection` button appears above it.
22. Choose `All Panels` (or press `⇧⌘R` from `Pure Reader`) and confirm your panels restore cleanly; resize the window down to `720×640` and verify zero horizontal overflow.

Pass criteria: demo explanation, history save feedback, history selection, favorite toggle, layout preset persistence, collapsible zero-width sidebars, unified `Layout` menu workspace modes, `Pure Reader` round-trip, `720pt` half-screen resizing, History Detail review hierarchy, and History Detail typography all work.

Fallback: if the app launches in normal mode or the Library is empty, click `Load Demo Article` in the empty Reader screen. Without a saved API key, the app should switch to `Preview Mode`, so `Explain Selection` works without an API key.

If the app is reopened with the demo article selected and no key is saved, the Explain panel should still show `Preview Mode`.

If you import your own text, screenshot, or PDF while no key is saved, the Explain panel should not offer Preview for that imported document. It should show a gentle live-provider setup prompt with an `Open Settings` action.

## Normal App Path (R88 Settings & Voice Clarity)

Expected purpose: verify the modular 3-tab (`Models | Voice | General`) Settings studio, 2-group sidebar, Combo `Models ▾` picker with persistent `/models` cache, 1-click 400 model recovery, locked `Protocol` on official/proxy presets, open TTS model & gendered voice pickers, and inline `Voice` latency/fallback banner.

1. Launch normal mode and open Settings from the toolbar gear button or `Command + ,`.
2. Confirm the top bar shows `Models | Voice | General` and `Done`, and the `Models` sidebar shows 2 groups (`OFFICIAL` with 8 official providers and `PROXY & CUSTOM` with `OpenRouter`, `SiliconFlow`, and `Custom`).
3. Select `Gemini` (or `DeepSeek`): confirm late-2026 default models (`gemini-3.8-flash` / `deepseek-flash`), expand `Advanced`, and confirm `Protocol` is read-only (`预设已锁定`) with a 1-line Chinese protocol note; select `Custom` and confirm `Protocol` exposes the interactive 3-option menu with a live 1-line Chinese explanation.
4. Click `Models ▾` next to the model input to open the unified picker (`官方推荐` + `账号可用模型`), or click `Sync` when a key is saved to refresh and persist both Chat and TTS models across Settings reopen.
5. On a non-custom preset, if `Test & Activate` hits a 400 unsupported-model error (e.g. a mistyped model ID), confirm the diagnostic card shows `模型名称不受支持或不存在 (400)` and a 1-click `改用 <defaultModel> 并重测` button.
6. Switch to the `Voice` tab: confirm the quiet top strip explains that `朗读独立于精讲`, select `Gemini` with `3.8 Flash Lite · 极速推荐` and a gendered voice (`Kore · 女声（沉稳清晰）` or `Charon · 男声（沉稳播音）`), switch `Style` (`Natural` / `Storyteller` / `Coach`) confirming voice selection stays locked, and click `Test Voice` to verify the inline green latency strip (`· <ms> ms`) or warm amber Chinese fallback banner directly beneath `Test Voice`.
7. Switch to the `General` tab: confirm `Version` displays `0.47.0 (build 47)` alongside `Updates` and `Privacy`.

Pass criteria: Settings cleanly isolates Explain (`Models`) from Pronunciation (`Voice`), protects official protocols, caches `/models` for both Chat & TTS, locks voice gender across styles, and reports real latency or plain-Chinese fallback inline.

## R85 Reader & Explain Studio + Offline Speech Checks

Expected purpose: verify the floating selection pill, `Aa` typography & paper tones, PDF page jump/zoom/outline, `Explain | History` studio workspace, live History search, and offline native pronunciation.

1. Open a Text document, scroll partway down, and drag to select a sentence: confirm the floating glass pill (`Explain ⌘↩`, `Listen`, `Copy`) appears only after releasing the mouse (never flickering mid-drag), dismisses immediately on scroll, and `⌘C` still copies natively without focus loss.
2. Open the `Aa` popover in the Reader header and switch between `Sans`/`Serif`, `14–22 pt`, `Spacing`, `Focused`/`Wide`/`Full`, and `Warm Paper` (in both Light and Dark macOS appearance); confirm the current scroll position and any active reveal highlight stay intact, and preferences persist across relaunch.
3. Open a PDF document (preferably with a table of contents): confirm the header shows `Page X / N` (clicking opens `Go to Page` jump popover), `− / Fit / +` zoom controls, and `Outline` (when TOC exists); select text in the PDF and verify the floating pill appears cleanly near the selection (or bottom-center fallback if clipped).
4. Trigger `Explain ⌘↩` from the floating pill: confirm the right panel switches to `Explain`, shows the calm skeleton pulse while analyzing, and renders the unified editorial note with 1-click Favorite, Listen, Copy note, and interactive `可复用表达` phrase chips (each speakable and copyable).
5. Switch to the `History` tab in the right panel: confirm live search filters across English quotes, Chinese summaries, and key phrases alongside `All / Favorites` and `This Book` toggles, and clicking any row opens its note in `Explain` with `← Current` return.
6. Open `Settings > Pronunciation`, toggle `US English` / `UK English` and `0.85× / 1.0× / 1.15×`, and click `Test Voice`; confirm speech plays offline and stops cleanly when switching voices, changing documents, or returning to Bookshelf (`Command + 0`).
7. Open the Reader header `⋯` menu and Library sidebar context menu to verify `Rename...` uses inline validation and `Delete Document` still asks for confirmation.

Pass criteria: Text/PDF reading studio controls, floating selection pill, `Explain | History` workflow, and offline native pronunciation all work smoothly without resetting scroll or stealing keyboard focus.

## R84 Dedicated Bookshelf Checks

Expected purpose: verify Dedicated Bookshelf navigation, covers, progress tracking, search/filter/sort, drag-and-drop multi-file import, `★ N` review jump, rename, and delete.

1. Launch the app with an existing library; confirm cold start opens directly into the last-read document in Reader. When the library is empty, confirm it starts on Bookshelf.
2. Click the toolbar `Bookshelf` button or press `Command + 0`; confirm the full-window Bookshelf opens, `sidebar.left`, `Layout`, and `sidebar.right` toolbar controls hide, and `Command + Return` does not trigger Explain while on Bookshelf.
3. Confirm PDF cards show page-1 covers, screenshot cards show top-aligned thumbnails, text cards show calm editorial paper covers, and the active book has a `1.5pt` teal border + `Reading` badge without a duplicate top banner.
4. Open a multi-page PDF to page 5 and return to Bookshelf (`Command + 0`); confirm the card displays `Page 5 / N` and a subtle progress bar.
5. Test format filter capsules (`All` / `PDF` / `Screenshots` / `Text`), live search (matching title or body excerpt), `Sort` menu (`Recently Read`, `Recently Added`, `Most Favorited`, `Title`), and `Grid` / `List` toggle; relaunch and confirm Sort and Grid/List choice persist.
6. Click the `★ N` pill on a book card with favorites; confirm it opens that book in Reader with its sidebar favorites expanded (and exits `Explain Focus` if active).
7. Drag and drop one or more PDF/image/text files onto Bookshelf (or pick multiple files via `Import`); confirm inline import progress appears and Bookshelf stays open showing the newly added covers.
8. Use `⋯` or right-click `Rename...` to test saving a whitespace-only title (confirm inline orange validation error inside the sheet) and a valid trimmed title; also confirm `Delete Document` shows confirmation and preserves History/Favorites.

Pass criteria: Dedicated Bookshelf toggles smoothly via `Command + 0`, renders accurate covers and progress, persists sort/view preferences, isolates `★ N` review jumps from card opens, and validates rename/delete safely.

## R83 Sidebar, PDF Page Context & Updater Checks

Expected purpose: verify single-tree book-grouped collapsible Favorites, page-scoped PDF context extraction, and dual-mode update checks.

1. Favorite an explanation in two different books; confirm each book row shows a compact `★ N` disclosure pill and starts collapsed without auto-expanding when a star is toggled.
2. Click the `★ N` pill on an inactive book; confirm its favorites expand underneath without switching the currently open document in the Reader.
3. Click `Collapse All` in the `Library` header and confirm all expanded books collapse; reopen the app and confirm expansion state is preserved.
4. Delete a document that has favorites; confirm `Removed Sources` appears collapsed with `★ N`, expands on click, and still opens saved explanations with a missing-source hint.
5. In a multi-page PDF, select a common phrase on a later page that also appeared earlier in the book; explain it and confirm the explanation references the current page's surrounding passage rather than earlier pages.
6. Open `MurMur Reader > Check for Updates...` (or `Settings > Updates > Check for Updates...`); confirm `UpdateSheet` shows version `0.41.0 (build 41)`, detects `Local Git build` when launched from `dist/MurMur Reader.app` (or `Standalone app` otherwise), and displays any errors inline inside the sheet.
7. In Local Git mode when `origin/main` is ahead and the working tree is clean, confirm `Update & Relaunch` (or `Scripts/update-local.sh`) pulls, builds, repackages, and relaunches; if tracked edits exist, confirm automatic pull is blocked safely with `Copy Command`.

Pass criteria: sidebar favorites stay grouped and collapsible per book without mis-selecting documents, PDF context stays scoped to the selected page window, and update checks never block or corrupt a dirty checkout or broken build.

## R82 Trust & Safety Hotfix Checks

Expected purpose: verify per-preset Keychain isolation, Settings Cancel rollback, document delete confirmation, and text scroll restoration across document switches.

1. Open Settings, select `OpenAI`, paste a test key and save (or keep existing), then reopen Settings and switch to `DeepSeek` or `Kimi / Moonshot`; confirm it shows `No key saved for <Provider>` instead of reusing OpenAI's key.
2. In Settings, click `Custom` (leaving Base URL / Model empty); if a key was saved for another preset, confirm clicking `Remove` on a preset with a key works without Base URL errors, and clicking `Cancel` or pressing `Esc` restores the previously saved provider configuration without changing the active AI pill in Explain.
3. Switch between two long Text documents scrolled to different positions; confirm each document restores its own scroll position and text selection updates the Explain panel for the active document.
4. Click `Delete` in the Reader header, or right-click a document in the left Library sidebar and choose `Delete Document`; confirm the confirmation dialog asks `"Delete this document?"` and `Cancel` keeps the document while `Delete Document` removes it and preserves History/Favorites.

Pass criteria: per-preset keys stay isolated, Settings Cancel/Esc leaves active setup intact, document delete requires confirmation, and text scroll positions stay independent per document.

## History Control Check

Expected purpose: verify History stays manageable as saved explanations grow.

1. Create at least two saved explanations.
2. Click a History row and confirm it opens `History Detail`.
3. Confirm the selected row shows a `Viewing` marker and a stronger selected state.
4. Click `Back to Current` and confirm the current explanation returns.
5. Favorite a row and confirm its row metadata shows `Favorite`.
6. Confirm the same item appears in the left sidebar Favorites section.
7. In the left sidebar, click the same favorite and confirm the right panel opens its `History Detail`.
8. Confirm the left favorite row shows `Viewing in Explain`.
9. For a newly saved Text history item, confirm the Reader scrolls back to the original passage and briefly highlights it.
10. Confirm the highlight does not replace the current Explain selection card or imply a stale selection is active.
11. If the favorite belongs to another document, confirm the Library selection switches to that source document.
12. If the source document was deleted, confirm the saved explanation still opens and shows a missing-source hint.
13. Narrow the Explain column and confirm `Back to Current` stays fully readable, never `Back to...`. The header actions should stay grouped on one row when full labels fit, then stack vertically before the return button truncates.
14. Switch to `Explain Focus` while `History Detail` is open and confirm the review content stays in a readable-width column without an empty selection prompt or disabled explain button above it.
15. Confirm `Selected` reads as a source quote, `场景与语气` scans as short points, and `可复用表达` reads as compact phrase lines.
16. Click `Back to Current` and confirm the current explanation returns.
17. Click the trash button on a row.
18. Confirm the delete dialog names the selected history text.
19. Click `Cancel` and confirm the row remains.
20. Click the trash button again, confirm deletion, and verify the row disappears.
21. If more than ten history items exist, confirm only one page is shown at a time.
22. Use the left/right page buttons and the `Page X / Y` menu to jump between pages.
23. Confirm the document scope switch is labeled `Current Document`.
24. Confirm the switch shows a count like `1 here · 2 available`.
25. Turn it on and confirm History only shows saved explanations from the current document.
26. Turn it off and confirm History returns to the broader list.

Pass criteria: users can see which history item is open, persist favorite state, reopen favorites from the sidebar, see `Viewing in Explain`, return to the current explanation, jump back to newly anchored Text passages, keep the return action readable in narrow widths, review saved explanations without empty selection clutter, read saved explanation sections comfortably, mark useful items, delete unwanted history with confirmation, and navigate long history lists without crowding the Explain panel.

## OpenAI-Compatible Provider Check

Expected purpose: verify custom provider setup such as a cc switch or local proxy endpoint.

1. Open Settings from the toolbar gear button or with `Command + ,`.
2. Choose `Custom`.
3. Open `Connection Details`.
4. Choose the provider API type, usually `Chat Completions` for many compatibility proxies.
5. Enter the provider Base URL, such as a URL ending in `/v1`.
6. Enter the exact model name supported by the provider.
7. Paste the provider API key.
8. Click `Check Connection`.
9. Confirm Connection reports either `Connection OK` or a clear provider error.
10. If it fails, confirm the diagnostic does not expose the API key and gives a specific repair path such as switching API type, checking model spelling, or fixing the Base URL.
11. If successful, run `swift run NativeSpeakerAIValidation` and confirm it reports the same Provider / Connection protocol / API type / Model summary without printing the API key. If local Keychain lookup times out, export `AI_PROVIDER_API_KEY` for the live check or accept the Preview validation fallback.

Pass criteria: a compatible HTTP endpoint can be configured without code changes, and secrets remain in Keychain.

## Demo Settings API Key Check

Expected purpose: verify demo mode does not hide the API key preparation path.

1. Launch demo mode.
2. Open Settings from the toolbar gear button or with `Command + ,`.
3. Confirm Settings shows AI Provider fields and an API Key section with saved / not saved status.
4. Confirm Settings explains demo explanations use preview without a saved key and can use the selected provider after a valid setup is saved.
5. If an API key is available, paste it into the replacement field and click `Check Connection`. This should save the field before validating.
6. Confirm Connection reports either `Connection OK` or a clear error.
7. Save and close Settings.
8. Select a sentence in the Demo article and click `Explain Selection`.
9. Confirm the Explain header shows the compact live provider pill, the scroll content starts with the selection card, and the returned explanation saves to History.

Pass criteria: API key setup is discoverable in demo mode, the key is never shown as plain text, and a saved valid key enables live Explain from the Demo article.

## Text Import

1. Click `Paste Text`.
2. Paste this sample:

```text
Good reading practice is not about translating every word. It is about noticing how one sentence makes the next sentence easier.
```

3. Confirm the import sheet shows word and character counts.
4. Import the text.
5. Confirm the document appears in Library and opens in Reader.
6. Select `make the next sentence easier`.
7. Explain the selection.
8. Confirm the result is saved to History.
9. Favorite the saved History item.
10. Click the favorite in the sidebar and confirm the Reader scrolls back to `make the next sentence easier` with a temporary highlight.

Pass criteria: text import, selection, explanation, history persistence, and text source-anchor highlight work.

## History And Favorites Review

1. Save at least two explanations from the same document and one from another document.
2. Confirm the History header explains whether it is showing all saved explanations, favorites, or the current document only.
3. Switch between `All` and `Favorites`; confirm favorite rows show a compact `Favorite` badge.
4. Open a History row or a left-sidebar Favorite; confirm the active row shows a compact `Viewing` badge and the left-sidebar favorite says `Viewing in Explain`.
5. Toggle `Current Document`; confirm the visible count and rows update without hiding the active review unexpectedly.

Pass criteria: History/Favorites review remains dense but readable, active review state is visible, and the current-document scope is understandable without extra instruction.

Latest local note: R90 ships independent zero-width collapsible `Library` / `Explain` panels (`⌘\` / `⌥⌘\`), unified `Layout` menu (`All Panels`, `Pure Reader` `⇧⌘R`, `Explain Focus`), `720pt` MacBook half-screen `minWidth`, `⌥⌘L` / `Esc` speech shortcuts, and verbatim Gemini TTS (`speechMetadata.style` + HTTP 400 fallback + `gemini-v2` cache) at `0.47.0` build `47`.

## Screenshot Or Image Import

1. Create or choose an image that contains clear English text.
2. Click `Import`.
3. Select the image.
4. Confirm OCR creates a readable document.
5. If the image is a social or video-platform screenshot, confirm obvious UI noise such as navigation labels, action buttons, username metadata, standalone interaction counts, and short OCR interaction noise is reduced while the post body, video description, or comment text remains readable.
6. Select recognized text in Reader.
7. Explain the selection and confirm it saves to History.

Pass criteria: OCR produces readable text, screenshot cleanup does not remove the main English content, and the explanation loop works from the imported image.

## PDF Import

1. Choose a text-based English PDF.
2. Click `Import`.
3. Select the PDF.
4. Confirm the document appears in Library.
5. Confirm the import feedback says `PDF text layer imported` for a text-based PDF, or `PDF OCR fallback imported` for a scanned/image-only PDF.
6. Confirm the Reader can display or extract readable text.
7. Select text and explain it.
8. Confirm the result saves to History.
9. Confirm the Reader header shows `PDF selection ready` and the Explain selection card shows `PDF Selection Ready`.
10. With a live provider saved, confirm the Explain panel uses the compact top pill for provider status and starts the scroll content with the selection card, not a large `API Key Saved` card.
11. After explaining, confirm the saved notice says the current explanation is shown below and saved in History.
12. If selecting quoted text that starts with `I`, confirm obvious PDF text-layer artifacts such as `Tt wasn't`, `T'm` / `T’m`, `T said`, `IT mean`, or a standalone `a` line before a quoted first-person line such as `“T’m...` are cleaned in Selected text and History, including multi-line selections.
13. Confirm the explanation stays about the selected passage and nearby paragraph, not the beginning of the PDF.
14. Press `Command + A` or otherwise try a very large accidental selection in a long PDF or imported long text. Confirm the Explain panel shows `Selection Too Large` and the Selection card does not fill with the whole document.
15. Scroll to a later PDF page, quit the app, reopen it, and confirm the same PDF and page are restored.

Pass criteria: PDF import, extraction-path feedback, text extraction, selection-ready feedback, conservative PDF selection cleanup with correct nearby context, oversized-selection guard, explanation, history persistence, and page-level reading memory work.

Optional local probe before or after the manual PDF pass:

```sh
swift run NativeSpeakerPDFRegression
```

This checks the local imported PDF text layer for known cleanup patterns and Selection Size Guard behavior. It does not replace mouse selection, Explain, History, or `Command + A` app testing.

Latest local probe note: R71 prints page hints for the first quoted `T said`, quoted `IT mean`, and multi-line longshoreman matches after the probe passes. R72 user testing confirmed the real desktop app gate: mouse selection gestures, visible `PDF Selection Ready`, PDF cleanup in Selected text, Explain/History/Favorite flow, PDF saved-page return, `Back to Current`, and `Command + A` / large-selection `Selection Too Large` behavior.

## Dashboard Check

Open the project dashboard:

```text
http://127.0.0.1:8765/dashboard.html
```

Confirm the current round, verification evidence, and next-step roadmap match the latest Git tag.

Click the hero screenshot or `查看截图`. Confirm the screenshot opens in an in-page gallery, can be closed with `Close`, and can also be closed with the `Esc` key.

Confirm the `截图时间线` section shows a side-by-side Compare panel for the latest key screenshots.

## Window Memory Check

Expected purpose: verify the app returns to the user's last working window state.

1. Launch the app.
2. Move and resize the main window to a visibly different size and position.
3. Quit the app.
4. Relaunch the app.
5. Confirm the window returns near the last size and position while respecting the minimum usable size.

Pass criteria: window size and position are restored across relaunch, and the app remains resizable.

## Layout Preset Check

Expected purpose: compare reading-focused and review-focused workspace proportions without changing code.

1. Launch the app.
2. Open the toolbar `Layout` menu.
3. Choose `Reading Focus` and confirm the Reader becomes the dominant column.
4. Choose `Review Mode` and confirm the Explain panel becomes wider for reviewing explanation/history detail.
5. Choose `Split Screen` and confirm Library and Explain become narrower while Reader still fills the remaining window width.
6. Quit and reopen the app.
7. Confirm the last chosen preset is still active.
8. Choose `Reading Focus`, then `Balanced`, and confirm the workspace visibly changes with a smooth transition.
9. Confirm no large unused blank area appears on the right side after choosing `Split Screen` in a wide window.
10. Hover over the toolbar `Layout` button and confirm the in-app hint card appears near the top-right of the window.

Pass criteria: all recommended presets are selectable, visually distinct, smoothly animated, and the selected preset is persisted across relaunch.

## Custom Layout Check

Expected purpose: verify the user can test a layout by hand before saving it.

1. Launch the app.
2. Resize the app window from an edge or corner and confirm the window size changes.
3. Hover over the slim handle between `Library` and `Reader`; confirm it highlights and the cursor changes to left-right resize.
4. Drag the handle and confirm Library gets wider or narrower.
5. Drag the slim handle between `Reader` and `Explain`; confirm Explain gets wider or narrower.
6. Open the toolbar `Layout` menu and confirm the `Custom Layout` section is visible.
7. If no layout has been saved, confirm the menu shows `No Custom Saved`.
8. Choose `Save Current Layout`.
9. Confirm a `Custom layout saved` status appears.
10. Switch to `Balanced`, then choose `Custom`.
11. Confirm the saved custom ratio returns.
12. Quit and reopen the app.
13. Confirm `Custom` remains available and selected.

Pass criteria: window resize works, column handles are discoverable, drag feels stable, and saved Custom layout survives relaunch.

## Collapsible Panels & Unified `Layout` Workspace Check (R90)

Expected purpose: verify zero-width collapsible panels, unified `Layout` menu workspace modes, `Pure Reader` round-trip, `720pt` half-screen resilience, and reading/speech keyboard shortcuts.

1. Launch the app and verify the Reader toolbar shows `[sidebar.left]` + `[Bookshelf]` on the leading edge and `[Layout]` + `[Paste Text]` + `[Import]` + `[Settings]` + `[sidebar.right]` on the trailing edge (no separate `Focus` menu).
2. Click `[sidebar.left]` (or press `⌘\`) to hide `Library`, restart the app, and confirm the collapsed state persists while `Reader` keeps scroll position intact and `Explain` stays steady.
3. Click `[sidebar.right]` (or press `⌥⌘\`) to hide `Explain`, then press `⌘↩` on a selection and confirm `Explain` auto-expands without reopening a collapsed `Library`.
4. Press `⇧⌘R` twice to toggle `Pure Reader` and confirm your previous non-pure panel combination restores cleanly.
5. Open `Layout` > `Workspace` > `Explain Focus` to confirm full-window review; restart and confirm `Explain Focus` does not lock cold start out of reading.
6. Switch between proportion presets (`Reading Focus`, `Balanced`, `Review Mode`, `Split Screen`) while `Library` is collapsed and confirm `Library` stays collapsed.
7. Resize the main window down to `720×640` and verify zero horizontal overflow in both 2-column and 3-column states.
8. Select text, press `⌥⌘L` to listen, and press `Esc` mid-playback to confirm speech stops immediately (while `Esc` still dismisses sheets/popovers normally).
9. If using Gemini 3.8 TTS, verify speech begins directly with the selected English words (no spoken `"Read aloud..."` prompt prefix).

Pass criteria: panel visibility persists across restarts, `Pure Reader` round-trips cleanly, `720pt` never overflows, `Esc` stops speech cleanly, and Gemini TTS reads verbatim user text.

## Keychain Vault & Persistent Local Signing Check (R91)

Expected purpose: verify zero-prompt cold start/browsing, single consolidated Keychain vault migration, non-destructive Deny recovery, and 1-click persistent local signing.

1. Launch `MurMur Reader` cold with previously configured API keys, switch documents, and open `Settings (⌘,)`: confirm **0** Keychain password prompts appear on startup/browsing while all configured `key.fill` badges remain visible in `Settings > Models`.
2. Trigger `Explain ⌘↩` on a real selection and click **Deny** on the macOS Keychain prompt: confirm `FloatingSelectionPill` stays `Explain ⌘↩` (not `Setup AI`), `Settings > Models` keeps `key.fill` badges and shows amber `Keychain Locked` (not `Needs Key`), and the calm amber `KeychainLockedBanner` reassures that keys were not lost and points to clicking `始终允许`.
3. Click **`重新授权并精讲`** on the banner, enter your Mac login password, and click **`始终允许`** (far left): confirm Explain executes immediately in place and subsequent switches/follow-ups trigger **0** additional prompts for the rest of the session.
4. Open `Settings (⌘,) > General > Updates` and check `Update signing`: if currently `未开启（临时签名...）`, click **`开启升级免密保护`** once, complete the macOS trust prompt, and verify the app relaunches cleanly showing green `已开启（本机固定签名，更新版本免钥匙串弹窗）` (or `已开启（Apple 开发者证书...）`).
5. Confirm `dist/MurMur Reader.app` reports `0.48.0 (build 48)` and passes `codesign --verify --deep --strict "dist/MurMur Reader.app"`.

Pass criteria: zero prompts during cold start/Settings browsing, at most 1 prompt to unlock the consolidated vault, non-destructive recovery on Deny, and persistent signing active with seamless relaunch.

## Toolbar Help Check

Expected purpose: make icon-only controls predictable before clicking.

1. Hover over the `Demo` status icon.
2. Confirm the in-app hint card explains Demo uses preview explanations until an API key is saved.
3. Hover over `sidebar.left`, `Bookshelf`, `Layout`, `Paste Text`, `Import`, `Settings`, and `sidebar.right`.
4. Confirm each hint names the control and describes the action.

Pass criteria: top toolbar controls can be understood before clicking, without waiting for macOS system tooltip timing.

## Expressive Neural Speech & Follow-up Q&A Check (R86)

Expected purpose: verify offline anti-spelling pronunciation, optional online neural TTS settings/fallback/cache, and contextual Follow-up Q&A (`追问笔记`).

1. Open `Settings > Pronunciation`, keep `Voice Engine` on `System Offline`, check the installed voice quality readout, and click `Test Voice`. Confirm `"Ohhhh, I didn't realize you meant that!"` pronounces `"Oh"` naturally without spelling out `"O-H"`.
2. Switch `Voice Engine` to `Gemini` (or `OpenAI` / `xAI Grok` / `Custom`), verify `Style` (`Natural` / `Storyteller` / `Coach`) and the per-engine speech API key section appear, and confirm switching engines without saving a key falls back cleanly to offline speech with a status notice when clicking `Listen` or `Test Voice`.
3. If testing with a valid online speech key, click `Listen` on a selection, note header, or `可复用表达` capsule; confirm a fixed-size spinner appears inside the button without shifting neighboring pills, replays near-instantly from `Audio Cache` on a second tap, and `Settings > Pronunciation > Audio Cache > Clear` resets cache size to `Zero KB`.
4. Explain a passage in Demo or live mode, scroll to the bottom of the study note, and verify only the single-line `Ask a follow-up...` bar is visible when idle.
5. Click inside `Ask a follow-up...`, confirm the 3 Chinese quick-ask chips (`给两个生活例句`, `换更口语的说法`, `讲讲语气和潜台词`) appear, click one chip, and confirm the note auto-scrolls and saves a borderless `Q` + Chinese answer under `追问笔记`.
6. Hover over a saved `追问笔记` item to confirm the delete button appears cleanly, click Copy Note to verify `追问笔记` is included in clipboard output, and search a word from the follow-up in the `History` tab.

Pass criteria: Listen buttons never jump layout while loading, online failures fall back to offline speech with a clear status notice, and Follow-up Q&A persists, searches, copies, and deletes cleanly.

## Stop The Background App

If the app was started in the background:

```sh
kill $(cat /tmp/native-speaker-reader-app.pid)
```

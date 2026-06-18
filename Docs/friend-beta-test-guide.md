# MurMur Reader Friend Beta Test Guide

Use this guide for the first small macOS friend test. This is a private beta, not a public release.

## Current Scope

- Status: private friend beta.
- Target tester count: 1 trusted macOS friend first.
- Primary goal: learn whether a non-developer can install, open, configure, read, explain, save, and review without hand-holding.
- Supported platform for this pass: macOS 14+ on Apple Silicon.
- First tester profile: technical user / full-stack engineer with their own provider API key, so live provider setup and UI/interaction critique are in scope.
- Not promised yet: Intel Mac support, iOS/iPadOS app, Windows app, Mac App Store distribution, public direct download, automatic updates, or notarized installation.

## What To Send

For the first friend test, prefer a small manual handoff instead of a public download page:

- The generated `MurMur Reader.app` bundle or a zipped copy of it.
- For a technical tester, the GitHub + CLI path in `Docs/technical-tester-quickstart.md` is preferred.
- This test guide or a shorter plain-language version of it.
- The short handoff message in `Docs/friend-beta-handoff-message.md`.
- A short note that the app is not notarized yet and may require extra macOS security steps to open.
- A reminder that the tester should use their own provider API key only if they are comfortable doing so.

Do not send API keys, local app data, imported PDFs, screenshots containing private reading text, `.env` files, Keychain values, or Application Support data.

## Install And Open

1. Copy `MurMur Reader.app` to a local folder such as `Applications` or `Downloads`.
2. Try to open it by double-clicking.
3. If macOS blocks the app because it is from an unidentified developer, record the exact message.
4. If needed, use Finder right-click > `Open`, then confirm opening.
5. Confirm the app opens to the main MurMur Reader window.

Pass signal: the tester can open the app and reach the main window without using Terminal.

## First-Run Reading Loop

1. Open the app.
2. Click `Load Demo Article` if the Library is empty.
3. Select a short sentence.
4. Confirm the right Explain panel shows the selected text.
5. Click `Explain Selection`.
6. Confirm a structured explanation appears.
7. Favorite the saved explanation.
8. Open the favorite from the left sidebar.
9. Click `Back to Current`.

Pass signal: the tester understands the select -> explain -> save -> review loop.

## Live Provider Setup

1. Open Settings from the toolbar gear button or `Command + ,`.
2. Choose a provider preset.
3. Paste an API key only if the tester already has one and is comfortable using it.
4. Click `Check Connection`.
5. If it fails, record the visible title and suggestions.
6. If it succeeds, import or paste a short real English text and explain one sentence.

Pass signal: Settings feels understandable, API key status is clear, and any failure gives an actionable next step.

## Text Or PDF Test

Ask the tester to try one simple real item:

- Paste a short paragraph, or
- Import a small text-based English PDF.

Then:

1. Select one sentence or short paragraph.
2. Explain it.
3. Confirm the explanation is about the selected passage.
4. Favorite it.
5. Reopen it from History or Favorites.

Pass signal: the app works with the tester's own reading material, not only the demo article.

## What Feedback To Collect

Ask for plain observations, not polished bug reports:

- What was the first confusing moment?
- Did macOS block opening the app?
- Did Settings feel safe and understandable?
- Could they tell whether an API key was saved?
- Did they know what to select before clicking Explain?
- Did PDF selection work if they tried a PDF?
- Did History and Favorites feel useful?
- As a front-end engineer, what UI hierarchy, density, wording, or interaction details felt off?
- Did anything feel slow, broken, crowded, or scary?

If they share screenshots, remind them to avoid exposing API keys, private text, or account pages.

## Known Limits For This Beta

- The app is not notarized yet.
- The build is intended for macOS 14+ Apple Silicon first.
- iOS/iPadOS support is not ready for tester installation yet.
- Windows support is out of scope.
- Exact PDF page-internal highlighting is deferred; PDF saved explanations currently return to the saved page.
- Imported screenshots/OCR do not save precise OCR coordinates yet.
- Automatic updates are not implemented.

## Owner Checklist Before Sending

Run from the repo root:

```sh
Scripts/verify-round.sh --no-ai-validation
NSR_CREATE_DESKTOP_ALIAS=1 Scripts/package-macos-app.sh
xattr -cr "dist/MurMur Reader.app"
ditto -c -k --keepParent --norsrc --noextattr --noqtn --noacl \
  "dist/MurMur Reader.app" \
  "dist/MurMur Reader-0.40.0-friend-beta.1-macos-arm64.zip"
```

Then confirm:

- `dist/MurMur Reader.app` opens locally.
- The zip package, if created, contains only the `.app` bundle and optional docs, not local app data.
- Version and known limits are communicated.
- No secrets or private imported reading data are included in the handoff.
- The tester knows this is a private beta and can stop at any point.

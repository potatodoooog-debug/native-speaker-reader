# Technical Tester Quickstart

Use this path for a technical friend tester who prefers a GitHub link, terminal commands, or an agent workflow over a manual zip handoff.

## Scope

- Private friend beta, not a public release.
- Current supported tester target: macOS 14+ on Apple Silicon.
- Current app version: `0.40.0` build `40`.
- Current app bundle signing: ad-hoc, not notarized.
- iOS/iPadOS, Windows, Intel Mac validation, automatic updates, and public release packaging are not part of this pass.

## Fast Path

```sh
git clone https://github.com/potatodoooog-debug/native-speaker-reader.git
cd native-speaker-reader
Scripts/verify-round.sh --no-ai-validation
NSR_CREATE_DESKTOP_ALIAS=1 Scripts/package-macos-app.sh
open "dist/MurMur Reader.app"
```

If macOS blocks first launch, try Finder right-click > `Open`. Record the exact message if it still fails.

## What To Test

1. Open the app and load the Demo Article if the Library is empty.
2. Select a short sentence.
3. Click `Explain Selection`.
4. Favorite the saved explanation.
5. Open it from the left sidebar Favorites.
6. Click `Back to Current`.
7. Open Settings.
8. If comfortable, enter your own provider API key, run `Check Connection`, then explain one short real text or PDF selection.
9. Try one small text-based PDF if available.
10. Note any UI hierarchy, density, copy, or interaction friction.

## Privacy Rules

- Do not send API keys back to the project owner.
- Enter API keys only in MurMur Reader Settings; the app stores them in macOS Keychain.
- Do not paste `.env`, Keychain values, account pages, private documents, or sensitive screenshots into feedback.
- If using an agent, instruct it not to read or print secrets.

## Agent Prompt

Use this with Claude, Codex, or another local coding agent:

```text
You are helping me test MurMur Reader as a private macOS friend beta.

Repo:
https://github.com/potatodoooog-debug/native-speaker-reader

Please:
1. Clone the repo if needed.
2. Read README.md, Docs/technical-tester-quickstart.md, Docs/friend-beta-test-guide.md, and Docs/friend-beta-handoff-message.md.
3. Do not read, print, log, or expose any API key, .env value, Keychain item, account page, private document, or sensitive screenshot.
4. Run:
   Scripts/verify-round.sh --no-ai-validation
   NSR_CREATE_DESKTOP_ALIAS=1 Scripts/package-macos-app.sh
5. Open dist/MurMur Reader.app.
6. Help me test Demo, Settings, Check Connection with my own key if I choose to enter it manually, real text/PDF Explain, History, Favorites, and Back to Current.
7. Summarize feedback by category: install/open, Settings/API key, Demo flow, real text/PDF Explain, History/Favorites, UI/interaction, performance, privacy concerns.

Do not modify the repo unless I explicitly ask.
```

## Feedback Format

```text
Environment:
- Mac model / chip:
- macOS version:
- Opened by zip or clone:
- App version shown or package used:

Install/Open:
- Did it open?
- Any macOS security prompt?
- Exact message if blocked:

Settings/API key:
- Was provider setup clear?
- Did Check Connection pass?
- If not, what visible error or suggestion appeared?

Reading loop:
- Demo Explain:
- Real text Explain:
- PDF Explain:
- History/Favorites:
- Back to Current:

UI/interaction:
- Confusing:
- Crowded:
- Too technical:
- Trust/safety concerns:
- Front-end polish suggestions:

Other:
- Performance:
- Bugs:
- Screenshots attached? Confirm no secrets/private text:
```

## Owner Notes

For this tester profile, GitHub + command-line setup is the preferred path. Keep the manual zip available as a fallback, but do not treat zip delivery as the only friend beta route.

# Friend Beta Handoff Message

Use this as the short message for the first technical macOS tester.

```text
I have a private beta of MurMur Reader ready for a very small macOS test.

Scope:
- macOS 14+ on Apple Silicon.
- Private beta only, not a public release.
- The app is ad-hoc signed and not notarized yet, so macOS may require right-click > Open on first launch.
- No automatic updates yet.

What I want you to test:
1. Can you unzip and open the app?
2. Does the first-run flow make sense?
3. Can you load the Demo Article, select text, explain it, favorite it, reopen it from Favorites, and return with Back to Current?
4. If you are comfortable using your own provider API key, open Settings, choose a provider preset, paste your key, run Check Connection, then try explaining your own short text or PDF.
5. Please note where the UI feels confusing, crowded, too technical, or not trustworthy.

Privacy:
- Please do not send me your API key.
- The key should be entered only inside the app Settings and is stored in your macOS Keychain.
- If you share screenshots, please hide API keys, account pages, private document text, or anything sensitive.

Known limits:
- Current build is Apple Silicon only.
- Not notarized yet.
- iOS/iPadOS and Windows are not test targets yet.
- PDF saved explanations return to the saved page, but exact page-internal highlighting is not implemented yet.
```

Suggested attachment:

- `MurMur Reader-0.40.0-friend-beta.1-macos-arm64.zip`
- Optional: `Docs/friend-beta-test-guide.md`

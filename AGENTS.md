> **Install / Test Agents (Read First)**: If the user asked you to install, launch, or test MurMur Reader on their Mac (not develop this repo), follow only the `Quick Install (For Friends & AI Agents)` section in `README.md` and `Docs/technical-tester-quickstart.md`. Do **not** modify tracked repository files or run `git commit`/`git push` (tracked edits pause built-in `Update & Relaunch`).

# AGENTS.md

Rules for agents working in this repository.

## Start Here

Before making changes, read:

- `STATE.md`
- `LOOP.md`
- `README.md`
- `Docs/maintenance-log.md`
- `Docs/manual-app-smoke-test.md`
- `Docs/dashboard.html`
- Relevant source files for the current round

Treat `STATE.md` as the current handoff snapshot and `LOOP.md` as the round workflow.

## Project Priorities

- Product quality is the highest priority: MurMur Reader should feel polished, visually calm, and easy to follow.
- UI changes must improve hierarchy, state feedback, discoverability, consistency, and protection from mistakes.
- Ordinary users should be able to do the right thing by following the interface, not by reading technical notes.
- Settings should stay preset-first and user-facing. Do not turn it into a raw provider configuration form.
- Explain and History should serve the reading-learning loop: select text, explain it, understand it, and review it later.

## Safety

- Never write API keys, tokens, private keys, `.env` values, or credentials into code, docs, screenshots, logs, or commits.
- API keys belong only in Keychain or local environment variables.
- Do not add analytics, telemetry, or network calls unless explicitly requested.
- Do not migrate internal package/product names, bundle id, Keychain service, UserDefaults keys, or Application Support paths unless that migration is the round purpose.

## Development Rules

- Keep diffs small and reviewable.
- Do not rebuild or re-scaffold the project.
- Prefer existing SwiftUI, view model, repository, and SwiftPM patterns.
- Prefer real sample-driven fixes over broad rules.
- Add or update checks when behavior changes.
- For UI or workflow changes, apply the Product Design Gate in `LOOP.md`.

## Verification

Prefer these checks:

```sh
swift build
swift run NativeSpeakerCoreChecks
swift run NativeSpeakerSmokeTests
Scripts/verify-round.sh --no-ai-validation
```

For packaging-sensitive rounds:

```sh
Scripts/verify-round.sh --package
```

For local real-PDF regression when the representative PDF exists:

```sh
swift run NativeSpeakerPDFRegression
```

## Documentation And Git

Use a lightweight round documentation cadence:

- Every meaningful round: update `STATE.md` (concise handoff snapshot) and `Docs/maintenance-log.md` (round log entry).
- Only when user-facing behavior or workflows change: update `README.md` and `Docs/manual-app-smoke-test.md`.
- Only on major visual milestones: update `Docs/dashboard.html` (and screenshots in `Docs/assets/`).
- `LOOP.md` only when the process itself changes.
- Never write hardcoded macOS user home directory paths into tracked docs.

Close successful rounds with commit, tag, and push.

## Tooling Stance

- Prefer the existing lightweight project harness first.
- Do not introduce external loop engineering tools yet.
- Do not add `awizemann/harness`, SnapshotTesting, ViewInspector, SwiftLint, SwiftFormat, TCA, or other major tooling unless the trigger conditions in `Docs/maintenance-log.md` are met and the user agrees.

# MurMur Reader Development Loop

This file records the project loop used to develop MurMur Reader. It is a lightweight Markdown process, not an automation tool or external harness.

## Form

- Local first: keep this file in the repository root so it is available beside the code.
- GitHub synced: commit and push it with each round so another machine, collaborator, or future thread sees the same process.
- Project-specific first: keep the examples tied to MurMur Reader until the loop has survived a few more real rounds.
- Tool-light: prefer the existing SwiftPM checks and project scripts before adding outside loop frameworks.

## Round Loop

1. Check state.

```sh
git status --short --branch
git log -1 --oneline --decorate
git tag --points-at HEAD
```

2. Read the local context.

- `AGENTS.md`
- `README.md`
- `Docs/dashboard.html`
- `Docs/maintenance-log.md`
- `Docs/manual-app-smoke-test.md`
- `STATE.md`
- Relevant source files for the round

3. Pick one small target.

- Name the round purpose in one sentence.
- Identify files to change before editing.
- Prefer real sample-driven fixes over broad rules.
- Defer architecture libraries unless the current problem clearly needs them.

4. Apply the Product Design Gate when the round affects UI, UX, or workflow.

- Does this make the ordinary user more likely to do the right thing by following the interface?
- Is the visual hierarchy calmer and clearer, not louder or more cluttered?
- Are state changes visible, timely, and understandable without technical knowledge?
- Are Settings still preset-first and user-facing rather than a technical form?
- Do Explain and History still support the learning loop: select, explain, understand, review?
- Is there enough misoperation protection, recovery, or clear next action?
- Does the change fit the existing app style and interaction patterns?

5. Implement a reviewable diff.

- Keep the change scoped to the selected target.
- Preserve existing product names, storage paths, and Keychain behavior unless a migration is the round purpose.
- Do not add secrets, telemetry, or new network calls.
- Add or update checks for behavior changes.

6. Verify from fastest to broadest.

Use the narrowest useful checks while developing:

```sh
swift build
swift run NativeSpeakerCoreChecks
swift run NativeSpeakerSmokeTests
```

Close a normal round with:

```sh
Scripts/verify-round.sh --no-ai-validation
```

Close a release-like or packaging-sensitive round with:

```sh
Scripts/verify-round.sh --package
```

7. Update project memory (lightweight cadence).

- Every meaningful round: `STATE.md` (concise handoff snapshot) and `Docs/maintenance-log.md` (purpose, implementation, user value, verification, reusable lesson).
- Only when user-facing behavior or workflows change: `README.md` and `Docs/manual-app-smoke-test.md`.
- Only on major visual milestones: `Docs/dashboard.html` and screenshots in `Docs/assets/`.
- `AGENTS.md`: stable entry rules for future agents, only when repo-level rules change.
- Never write hardcoded macOS user home directory paths into tracked docs.

8. Close with Git.

```sh
git status --short
git diff --check
git add LOOP.md STATE.md README.md Docs/maintenance-log.md Docs/dashboard.html
git commit -m "Document development loop"
git tag r50-loop-documentation-baseline
git push origin main --tags
```

9. Hand off clearly.

Each round summary should include:

- Purpose
- What changed
- User value
- Verification result
- Files changed
- Next recommended step

## Exception Protocol

The loop is a default rhythm, not a rule that overrides judgment. If something feels outside the loop, stop expanding the change and make the anomaly explicit.

1. Name the anomaly in one sentence.
2. Reproduce or inspect it with the smallest practical experiment.
3. Classify it as one of:

- Product bug
- Test or harness gap
- Documentation or handoff gap
- Local environment issue
- Not actionable yet

4. Decide the smallest next action:

- Fix code when the behavior is wrong and reproducible.
- Add a check when the behavior could regress.
- Update docs or `STATE.md` when the issue is a handoff gap.
- Record and defer when the issue depends on local environment or needs more real samples.

5. Verify visual evidence with exact data when details matter.

- Screenshots are good for spotting symptoms, layout, and user-visible state.
- Small glyphs, punctuation, quotes, apostrophes, and OCR-like artifacts must be converted into an exact string sample before calling a cleanup fixed.
- If the issue is text cleanup, add a minimal regression using the raw observed string, not only the expected cleaned string.

6. Update the loop only when the pattern is likely to recur.

Do not keep pushing through the checklist when the evidence does not match the expected shape. The right move is to pause, name the exception, and then continue deliberately.

## Loop Layers

- Core loop: `LOOP.md`, `STATE.md`, maintenance log, small target, reviewable diff, verification, commit/tag/push.
- Harness layer: `Scripts/verify-round.sh`, `swift build`, CoreChecks, Explain quality checks, SmokeTests, AI validation, and packaging checks as needed.
- Skill layer: optional expert help for the current round, such as PDF, SwiftUI/design, accessibility, documents, or browser verification. Skills are not mandatory every round. Prefer the project's Product Design Gate first; install or enable external GitHub skills only when the round needs broader design critique, unfamiliar platform guidance, or repeated manual judgment would slow the work.
- Future tooling: external loop or UX harness tools stay deferred until repeated manual friction proves they are worth the dependency.

## Visual Milestones

Dashboard screenshots are visual milestones, not mandatory round artifacts. Add or refresh them when a round changes the visible product shape in a way future reviewers should see, such as major layout, Settings, Reader, Explain, History, or onboarding changes.

Do not add screenshots just because a round happened. Skip screenshots for internal cleanup, text-layer fixes, docs-only process updates, harness changes, or small copy changes unless the visual result matters.

Screenshots must never expose API keys, secrets, private data, or sensitive logs.

## Reuse By Other Projects

This loop can be reused as a template after it has been tested across more MurMur Reader rounds. For another project, replace the app-specific commands, state file, manual smoke checklist, and verification gates. Keep the same principles: small target, local context, sample-driven changes, fast checks, documented handoff, commit/tag rollback point.

## Optimization Plan

- First stage: keep the loop as local Markdown and GitHub-synced project memory.
- Second stage: after two or three more successful rounds, trim repeated wording and extract a neutral template.
- Third stage: only consider automation if manual repetition becomes the bottleneck.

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

4. Implement a reviewable diff.

- Keep the change scoped to the selected target.
- Preserve existing product names, storage paths, and Keychain behavior unless a migration is the round purpose.
- Do not add secrets, telemetry, or new network calls.
- Add or update checks for behavior changes.

5. Verify from fastest to broadest.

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

6. Update project memory.

- `README.md`: user-facing capabilities and commands.
- `Docs/manual-app-smoke-test.md`: real app checks.
- `Docs/dashboard.html`: current round, next step, and searchable history.
- `Docs/maintenance-log.md`: purpose, implementation, user value, verification, reusable lesson.
- `STATE.md`: current status and next candidate tasks.

7. Close with Git.

```sh
git status --short
git diff --check
git add LOOP.md STATE.md README.md Docs/maintenance-log.md Docs/dashboard.html
git commit -m "Document development loop"
git tag r50-loop-documentation-baseline
git push origin main --tags
```

8. Hand off clearly.

Each round summary should include:

- Purpose
- What changed
- User value
- Verification result
- Files changed
- Next recommended step

## Reuse By Other Projects

This loop can be reused as a template after it has been tested across more MurMur Reader rounds. For another project, replace the app-specific commands, state file, manual smoke checklist, and verification gates. Keep the same principles: small target, local context, sample-driven changes, fast checks, documented handoff, commit/tag rollback point.

## Optimization Plan

- First stage: keep the loop as local Markdown and GitHub-synced project memory.
- Second stage: after two or three more successful rounds, trim repeated wording and extract a neutral template.
- Third stage: only consider automation if manual repetition becomes the bottleneck.

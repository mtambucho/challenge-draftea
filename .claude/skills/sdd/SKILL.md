---
name: sdd
description: Spec-driven flow of each challenge delivery, with its human approval gates.
when_to_use: Use when starting a delivery, before proposing a commit, before opening a PR and on any scope change.
---

# Flow of a delivery

The spec ([docs/spec.md](../../../docs/spec.md)) is closed. Each delivery in its section 6 follows these steps, in order.

## Gates that are not skipped

- **Nothing is committed until Martín approves the summary.**
- **Nothing reaches `main` until Martín does the merge.** The agent does not `git push` to `main` or `gh pr merge`.
- **The scope does not change silently.** If something in the spec cannot be met or it is better to change it, stop, explain and update the spec before touching code.
- **Time priority.** Functional requirements, tests and documentation come before any polish. The real time of each delivery is recorded.

## Steps

1. **Read** the feature in the spec, its acceptance criteria and the decisions it cites.
2. **New branch** from an updated `main`, with the name from section 6 of the spec.
3. **Implement** only that delivery's content. Tests go in the same branch.
4. **Verify** with `make check`. What the spec asks to check by hand is checked by hand.
5. **Document:**
   - note in `docs/features/NN-name.md`, under one page: what was done, how it was verified, what was left out and the real effort (human work, automatic execution, waits);
   - if there was a new trade-off, its row in `docs/decisions.md`.
6. **Summary to Martín:** what changed, real output of the checks, what could not be verified and what decisions the agent made on its own. No "it should work": report what was run.
7. **With his OK:** atomic commits in Conventional Commits, in English and without a co-author line; push the branch; PR against `main` with the summary.
8. **PR review** with the `pr-review` skill. Findings are fixed in the same branch.
9. **Merge:** done by Martín.

## Commits

- One per coherent change: it can be reviewed and reverted on its own.
- `feat:`, `fix:`, `test:`, `docs:`, `chore:`, `refactor:`. Subject in imperative, under 72 characters.
- The body explains the why when it is not obvious.

## If something fails

- A red test is not silenced or deleted: the cause is fixed or reported.
- If a spec decision turns out to be unviable on a platform, report it with the evidence and propose the alternative. It is not resolved outside the spec.

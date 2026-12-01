# Delivery 17 — README

**Branch:** `docs/readme-and-qa` · **Spec:** section 8 (R15, R16), delivery 6 of section 6 · **Decisions:** none new.

The number follows the order of the notes, not the spec's delivery number: `06` was already taken, and `16` belongs to the open PR #23.

## What was done

- **`README.md`:** replaces the three-line placeholder. It covers the eleven points of section 8 of the spec: how to run on Android, iOS and Web with the Flutter version; architecture and scalability; timebox trade-offs; state and side effects; offline and cache; Flutter Web; three clean code decisions with their files; testing; Git; the prioritized pending list; assumptions and how AI was used.
- **`docs/spec.md`:** the section 8 checklist is ticked. The README no longer has to publish the times: sections 6 (Time log) and 8 leave the effort in the delivery notes.
- The manual QA of this delivery is already recorded in `docs/qa-mobile.md` (PRs #19 and #24). The README summarizes it and links to it.

## How it was verified

| Check | Result |
|---|---|
| `make check` on this branch | Passes: format with no changes (139 files), analysis with no issues, app 401, client 77, cache 33, repository 62 (573) |
| Relative links of the README | Every target exists in the repository |
| Claims against the repository | File paths, class names, cache keys, schema version, TTL, timeouts, and test counts were read from the code and the delivery notes, not written from memory |

## What was not verified

- **The run commands were not executed for this delivery.** `make run`, `make run-web` and the release build with a static server are the ones used throughout the earlier deliveries; `python3 -m http.server` is given as an example of a static server and was not the one used in delivery 8.
- **Web QA on the current build** is still pending (see `docs/qa-mobile.md`); the README lists it as the first pending item.

## What was left out

- **A table of times in the README.** The brief asks for the trade-offs of the timebox, not for a time log. The effort of each delivery stays in its note; the "to be filled in" rows of the earlier notes are unchanged.
- **PR #23** (stop honoring "reduce motion") is open. The README does not describe "reduce motion"; if #23 is merged, the pending list gains its cost (users who ask for reduced motion see the animations) and the test count drops by 28.

## Real effort

- Agent execution: about 25 minutes (reading the spec, the decisions and the notes; writing; checking).
- Human work: direction and review by Martín (to be completed).

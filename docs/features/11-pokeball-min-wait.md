# Delivery 11 — The Poké Ball always waits before opening

**Branch:** `feat/pokeball-min-wait` · **Spec:** F7, A1 · **Decisions:** D32.

## What was done

When the artwork was already in the cache, the Poké Ball opened as the detail appeared, during the page transition, and the animation was not seen. Requested by Martín on 2026-12-01.

- **`PokeballReveal`** holds back what comes out of it until the page transition ends and then `AppMotion.pokeballMinWait` (700 ms, a first swing to each side). An artwork that arrives later opens as soon as it arrives, as before. With "reduce motion" there is no wait.
- The wait starts after the first frame: during the first build of a pushed route, its animation still reads as completed.
- If the page is leaving or covered when the wait ends, the opening is held until the page is current again.
- `lib/` only: `pokeball_reveal.dart` and the new token in `app_motion.dart`.

## How it was verified

| Check | Result |
|---|---|
| `make check` | Passes, on `main` with #17: app 311, client 71, cache 33, repository 61 |
| New tests | It waits even when the Pokémon is ready from the start; the wait starts when the page transition ends, and the Pokémon is not seen during it; reduce motion turned on during the wait shows the Pokémon at once; a page closed during its transition leaves nothing behind; it does not open while its page is leaving; in the detail, one wait spans loading and loaded |
| Updated tests | The opening and placeholder tests, in the component and in the detail view, now let the wait pass first |
| Release build in Chrome | Checked by Martín: the opening is seen when returning to a Pokémon already visited |

## What was left out

- The wait is not shortened when the user arrives by a direct link (no transition): it is the same 700 ms.

## Real effort

- Agent execution: about 20 minutes.
- Human work: direction and review by Martín (to be completed).

### Fixes during the PR review

| Finding | Fix |
|---|---|
| F7 said no animation delays data already available, against the new wait | F7 names the A1 minimum wait as the one exception |
| No tests for reduce motion during the wait, a page closed during its transition, or loading → loaded during the wait | Added, in the component and in the detail view |
| If the page was popped after its transition but before the wait ended, the opening ran while the page slid away | `_release` waits again while the route is not current |
| The comment about the post-frame start gave a reason not shown | It now states what the transition test showed |

This branch also carries the review fixes of PR #17 (merged before them): see `10-list-svg-artwork.md`.

# Delivery 11 — The Poké Ball always waits before opening

**Branch:** `feat/pokeball-min-wait` · **Spec:** F7, A1 · **Decisions:** D32.

## What was done

When the artwork was already in the cache, the Poké Ball opened as the detail appeared, during the page transition, and the animation was not seen. Requested by Martín on 2026-12-01.

- **`PokeballReveal`** holds back what comes out of it until the page transition ends and then `AppMotion.pokeballMinWait` (700 ms, a first swing to each side). An artwork that arrives later opens as soon as it arrives, as before. With "reduce motion" there is no wait.
- The wait starts after the first frame: while a route is being pushed, its animation is not wired to the transition until then.
- `lib/` only: `pokeball_reveal.dart` and the new token in `app_motion.dart`.

## How it was verified

| Check | Result |
|---|---|
| `make check` | Passes, on `main` with #16: app 297, client 71, cache 33, repository 60 |
| New tests | It waits even when the Pokémon is ready from the start; the wait starts when the page transition ends, and the Pokémon is not seen during it |
| Updated tests | The opening and placeholder tests, in the component and in the detail view, now let the wait pass first |
| Release build in Chrome | Checked by Martín: the opening is seen when returning to a Pokémon already visited |

## What was left out

- The wait is not shortened when the user arrives by a direct link (no transition): it is the same 700 ms.

## Real effort

- Agent execution: about 20 minutes.
- Human work: direction and review by Martín (to be completed).

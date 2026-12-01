# Delivery 18 — Simplify the detail artwork

**Branch:** `refactor/simplify-detail-artwork` · **Origin:** proposed by Martín on 2026-12-01, first step of the simplification of the delivery · **Spec:** F2, F3, section 7 · **Decisions:** D46 (retires D41; changes D19, D44 and D45).

## What was done

- **Why:** for a one-day brief with two screens, the animated 3D model was about 900 lines of code and tests to choose the image of one square of the detail, none of it asked by the brief (D46). The Poké Ball opening (A1, D32) stays: Martín's decision, after seeing the detail without it.
- **Detail artwork:** `PokemonDetailArtwork` loads the official artwork of the detail response (the artwork by id when the response has none) and hands it to `PokeballReveal` when it is ready, or "Artwork unavailable" when it does not load. It no longer needs a Cubit: it listens to the image, as it did before D41.
- **Removed (D41):** `PokemonArtworkCubit` and its state, `NetworkCubit`, `NetworkStatus.watchOffline`, the `loads*` checks and the animated source of `PokemonImages`, `animatedArtworkUrl` in the parser, the domain model and the saved detail, the `generation-ix` block of the fixtures, and the `.webp` rule of the service worker.
- **Tests:** removed with the code: the artwork Cubit, the network Cubit and their cases in the detail view, `PokemonImages`, `NetworkStatus`, the parser and the repository. The artwork group of the detail view has eight tests: the Poké Ball waits while the detail and the artwork load, the artwork comes out of it, one wait from loading to loaded, a revalidated detail with the same artwork (no replay) and with another one (loads it), the fallback by id, and the placeholder on failure. Widget tests get a local bitmap that is ready at once (`TestBitmap`), like the local SVG.
- **Docs:** spec (F2, F3, sections 6, 7 and 9), D46, D41, D19, D44 (its why and cost no longer describe the artwork Cubit), D45, `docs/qa-mobile.md` and the `pokeapi` skill.

- **Review of PR #26:** the spec and D46 now say that a response without artwork tries the artwork by id before the placeholder, as the code does; D46 records two costs (a change of pixel ratio replays the Poké Ball; a failed artwork keeps the placeholder until the page is left); two tests cover a revalidated detail.

## How it was verified

| Check | Result |
|---|---|
| `make check` | Passes: app 335 (was 375), client 71 (was 77), cache 33, repository 61 (was 62) |
| `fvm flutter build web --release` | Builds |
| Chrome headless (release build, static server), 390 × 844 and 1280 × 800: open a detail | The Poké Ball waits and opens, and the official artwork comes out; no `.webp` is requested |

## What was left out

- Not run on a phone or simulator. The mobile checklist of section 7 has to be repeated at the end of the simplification.
- The list still draws the SVG: the detail and its card show different images until the next step.
- Details already saved keep an unused `animatedArtworkUrl` field; the schema version does not change.
- The earlier delivery notes (12, 16) keep their mentions of the animated model: they record what was done then.

## Real effort

- Agent execution: about 1 hour, `make check` and the Web builds included. About 20 minutes of it went into removing the Poké Ball and putting it back.
- Human work: direction and review by Martín (to be completed).

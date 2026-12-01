# Delivery 18 — Simplify the detail artwork

**Branch:** `refactor/simplify-detail-artwork` · **Origin:** proposed by Martín on 2026-12-01, first step of the simplification of the delivery · **Spec:** F2, F3, section 7 · **Decisions:** D46 (retires D41; changes D19, D44 and D45).

## What was done

- **Why:** the detail chose its image by the network, with two Cubits, a check of each candidate before the Poké Ball opened, and a retry when a network came back: about 900 lines of code and tests for one square (D46). Martín kept the Poké Ball (A1, D32) and the animated model, in a simple form.
- **Detail artwork:** `PokemonDetailArtwork` tries, in order, the animated 3D model and the official artwork (from the response, or by id), and hands the first that loads to `PokeballReveal`; if none loads, "Artwork unavailable". Without a network the model fails at once and the saved artwork comes out. When the model comes out, the official artwork is downloaded too, so the detail has an image on its next visit without a network. The animated model stays out of the disk cache and the service worker, as before.
- **Removed (D41):** `PokemonArtworkCubit` and its state, `NetworkCubit`, `NetworkStatus.watchOffline`, the `loads*` checks of `PokemonImages`, and the swap to the animated model when a network comes back. The data layer is unchanged: the parser, the model and the saved detail keep the animated URL.
- **Tests:** removed with the code: the artwork Cubit, the network Cubit and their cases in the detail view, `PokemonImages` and `NetworkStatus`. The artwork group of the detail view has eleven tests: the Poké Ball waits while the detail and the image load, the artwork comes out of it, one wait from loading to loaded, the animated model comes out and the artwork is downloaded for later, the Poké Ball waits while the model loads, the artwork when the model fails, a revalidated detail with the same image (no replay) and with another one (loads it), the fallback by id, and the placeholder on failure. Widget tests get `TestBitmap`, a local bitmap that is ready at once; their animated images fail by default, as without a network.
- **Review of PR #26:** the spec and D46 say that a response without artwork tries the artwork by id before the placeholder, as the code does; D46 records the costs of a change of pixel ratio and of an image that failed; D44 no longer describes the artwork Cubit.
- **Docs:** spec (F2, F3, sections 6 and 7), D46, D41, D19, D44, D45, `docs/qa-mobile.md` and the `pokeapi` skill.

## How it was verified

| Check | Result |
|---|---|
| `make check` | Passes: app 338 (was 375), client 77, cache 33, repository 62 |
| `fvm flutter build web --release` | Builds |
| Chrome headless (release build, static server), 390 × 844 and 1280 × 800: open a detail | The Poké Ball waits and opens, and the animated model comes out |

## What was left out

- Not run on a phone or simulator. The mobile checklist of section 7 has to be repeated at the end of the simplification.
- When a network comes back with the detail open, the still image stays: the animated model shows the next time the detail is opened.
- The earlier delivery notes (12, 16) describe the animated model as it was then.

## Real effort

- Agent execution: about 1 hour 30 minutes, `make check` and the Web builds included. About 20 minutes went into removing the Poké Ball and putting it back, and about 20 into putting the animated model back in a simple form.
- Human work: direction and review by Martín (to be completed).

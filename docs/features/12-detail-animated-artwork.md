# Delivery 12 — Animated model in the detail

> Historical delivery note. The local packages were later moved to `lib/data/` and their tests to `test/data/`; current commands are `make check`, `make test-web` and `make build-web`. See [delivery 19](19-inline-data-packages.md).

**Branch:** `feat/detail-animated-artwork` · **Spec:** F2 (Content), F3 (Images), section 7 (manual QA) · **Decisions:** D19, D40, D41.

## What was done

- **`pokemon_api_client`:** the detail parser reads `sprites.versions["generation-ix"]`: Scarlet/Violet first, then Legends: Z-A. Anything unexpected reads as "no animation", never as an invalid response (D35). The three detail fixtures gained that section, taken from the same real responses.
- **`pokemon_repository`:** `PokemonDetail.animatedArtworkUrl`, saved with the detail. Details saved before it read as without it. `imageUrl` and `fallbackImageUrl` give the detail the same still image as the list card.
- **`NetworkStatus.watchOffline()`** and **`NetworkCubit`** (`lib/app/network/`), created once in `App`. It starts as `unknown` and follows the changes the system reports.
- **`PokemonDetailArtwork`** (now in its own file) shows the first image that loads:
  1. the animated model, if there is a network and "reduce motion" is off, from memory only (`NetworkImage`);
  2. the SVG of the card;
  3. the official artwork;
  4. the placeholder.

  It waits for the first answer about the network, behind the Poké Ball. When a network comes back, the animated model replaces the still image.
- **`web/pokedex_sw.js`:** `.webp` files are not saved.
- **Tests:** the SVG seam moved to `lib/app/cached_svg_loader.dart` (`svgLoaderFor`). `flutter_test_config.dart` compiles the test SVG once, outside the fake clock. `pumpApp` provides a network that is always there.

## How it was verified

| Check | Result |
|---|---|
| `make check` | Passes: app 332, client 77, cache 33, repository 62 |
| Detail tests | The animated model comes out of the Poké Ball; the SVG shows when the animation fails, without a network (without trying the animation), with "reduce motion", and for a detail without a URL; the animated model replaces the SVG when the network comes back; the cold start waits for the network answer; without an SVG, the artwork; without anything, the placeholder; memory-only provider decoded at its size |
| `NetworkCubit`, `watchOffline` | Unknown at start; reports none or available; follows changes; listens once; stops when closed; a failing system stream is ignored |
| Parser and repository | Scarlet/Violet, fallback to Legends: Z-A, `null`, three malformed shapes accepted without the animation; carried to the domain and saved; an old saved detail reads without it |
| Release build in headless Chrome, `/#/pokemon/25` | Online: the Scarlet/Violet WebP plays (two screenshots 400 ms apart differ). DevTools offline and reload: the SVG, served by the service worker, and no request for the WebP. Back online: the WebP is requested and replaces the SVG, with no reload |

## What was left out

- **Not verified on a device:** the airplane mode check on iOS and Android with the detail open. Covered by the widget tests with a simulated network.
- On a network without Internet, the animated model is tried and fails before the still image shows (the system reports a network).
- Details saved before this change get the animated URL when they are updated (TTL or stale-while-revalidate).

## Real effort

- Agent execution: about 1 h 15 min (analysis, code, tests, Chrome checks and docs).
- Human work: direction and review by Martín (to be completed).

### Fixes during the PR review

| Finding | Fix |
|---|---|
| Closing the page while its SVG was failing used the context of a disposed widget, an uncaught error | `_still` and `_loads` stop when the widget is no longer mounted |
| "Reduce motion" turned on during the download of the animated model did not stop it from showing | `_animated` checks again after the download |
| Turning "reduce motion" on with the animation on screen brought the Pokéball back | The animation stays until the still image is ready (`_showStill`) |
| A network that came back during the first load was not retried | The retry waits for that load to end |
| The wait for the network answer relied on `NetworkCubit` alone | It also ends after 3 s |
| The first answer of `NetworkCubit` could overwrite a newer change | A change reported meanwhile wins |

New tests cover each of them. `svgLoaderFor` stays a plain top-level variable, documented as the test seam: two files in `lib/` read it, so `@visibleForTesting` would flag them.


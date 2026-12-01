# Delivery 15 — Image pipeline out of the widgets, list Cubit split

**Branch:** `refactor/image-pipeline-and-list-cubit` · **Spec:** section 3 (injection), no scope change · **Decisions:** D44.

It comes from the review of the whole deliverable done on 2026-12-01: the image pipeline skipped the injection the rest of the app follows, and `PokedexCubit` kept its bookkeeping in private fields. It is a refactor: nothing the user sees changes.

## What was done

- **`PokemonImages`** (`lib/app/images/pokemon_images.dart`): the image cache, the Web and phone differences (who draws the SVG, whether bitmaps are resized) and the check that an image loads, in one class. `main` creates it (`PokemonImages.platform()`) and provides it. Removed: the top-level `svgLoaderFor`, `browserSvgImageFor` and `pokemonImageCacheManager`, and the static `imageFor` and `animatedImageFor` of the artwork widget.
- **`PokemonArtworkCubit`** (`lib/pokemon_detail/cubit/`): the choice of the detail image (D41) with its states (loading, animated, illustration, bitmap, unavailable). The detail Page provides it. `PokemonDetailArtwork` goes from 311 to 109 lines: it forwards the Pokémon, the network and "reduce motion", and draws the state.
- **`LoadedPages`** and **`PageRequests`** (`lib/pokedex/cubit/`): the items of each loaded page, and the requests in flight with their generation. `PokedexCubit` goes from 424 to 371 lines and from four mutable fields to two objects.
- **Files moved** to `lib/app/images/`: `image_cache.dart`, `cached_svg_loader.dart`, `frame_paced_queue.dart` and `browser_svg/`.
- A stale comment in `pokemon_list_image.dart` called animations optional polish (they are mandatory, D13).

## How it was verified

| Check | Result |
|---|---|
| `make check` | Passes: app 401 (before 356), client 77, cache 33, repository 62 |
| Existing tests | The 58 list Cubit tests, the list view and navigation tests pass unchanged. The detail view and list image tests pass with the new seam: they set the sources on a `TestPokemonImages` instead of on globals |
| New tests | `PokemonArtworkCubit` (20: order of the images, network unknown, back and never answering, reduce motion on and off, a replaced load, closing mid-load); `LoadedPages` (11); `PageRequests` (5); `PokemonImages` (16) |
| Tests removed or moved | Four tests of the removed globals; their cases are in `pokemon_images_test.dart` |

## What was not verified

- **Not run on a device or in a browser.** The behavior is covered by the widget tests that existed before; the Web path (`BrowserSvgImage`) and the disk cache were not exercised for real after the change.
- The test helpers that record which image URLs were asked for now record each URL once: the view builds the image again when it draws it, after the Cubit checked that it loads.

## What was left out

- `lib/app/` still mixes startup with shared pieces (failures, network, images), and the features import it while the router imports the features. Moving the shared part to its own folder touches every import and was left for a separate change.
- `PokedexCubit` keeps the refresh and saved-data notice rules: splitting them further would spread one flow over several files.

## Real effort

- Agent execution: about 45 min (design, implementation and tests).
- Human work: direction and review by Martín (to be completed).

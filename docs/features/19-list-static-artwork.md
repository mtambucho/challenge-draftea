# Delivery 19 — Official artwork in the list

**Branch:** `refactor/list-static-artwork`, stacked on `refactor/simplify-detail-artwork` (PR #26) · **Origin:** proposed by Martín on 2026-12-01, second step of the simplification · **Spec:** F1, F3, F6 · **Decisions:** D47 (retires D40 and D43, except the list body rebuild of D43; changes D2, D18 and D28).

## What was done

- **Why:** the SVG illustration needed two ways of drawing by platform, a queue of its own on Web and a loader of its own for the cache, for an image the brief does not ask for (D47).
- **List image:** `PokemonListImage` is an `Image` of the official artwork from `PokemonImages.bitmap`, decoded at the size shown on iOS and Android, with the placeholder icon when it fails. The card and the detail use the same URL and the same cache file.
- **Data:** `PokemonListItem.imageUrl` is the official artwork; `fallbackImageUrl` and `listImageUrlFor` are gone, and `listFallbackImageUrlFor` becomes `artworkUrlFor`.
- **Removed:** `CachedSvgLoader`, `BrowserSvgImage` and its Web rasterizing, `FramePacedQueue`, the SVG methods of `PokemonImages`, the SVG cache limit in `main`, the `flutter_svg`, `vector_graphics` and `web` dependencies, and their tests. Tests no longer compile a local SVG: `TestBitmap` is the only test image.
- **Docs:** spec (F1, F3, F6, section 6), D47, D40, D43, D2, D18, D28, `CLAUDE.md`, the `pokeapi` and `crear-feature` skills, `docs/qa-mobile.md`.

- **Review of PR #28:** images are decoded to fit the square keeping their aspect ratio (`ResizeImagePolicy.fit`), so an artwork that is not square is not stretched; a test helper comment no longer mentions an SVG.
- **Merge of `main`:** after #26 (squashed) and #27, the README lines about the SVG list image now describe D47.

## How it was verified

| Check | Result |
|---|---|
| `make check` | Passes: app 313 (was 338), client 77, cache 33, repository 61 (was 62) |
| `fvm flutter build web --release` | Builds |
| Chrome headless (release build, static server), 390 × 844 and 1280 × 800 | The list shows the official artwork in 2 and 6 columns; every image request is `official-artwork/{id}.png` with 200; opening a card shows the animated model in the detail, out of the Poké Ball |

## What was left out

- Scrolling was not measured again, on a phone or in Chrome with a slowed-down CPU; D43 measured the SVG, not this.
- Not run on a phone or simulator.
- A first visit downloads about 5 MB per page of 40 instead of about 1 MB.
- The earlier delivery notes (10, 14, 15) keep their mentions of the SVG: they record what was done then.

## Real effort

- Agent execution: about 30 minutes, `make check` and the Web build included.
- Human work: direction and review by Martín (to be completed).

# Delivery 14 — Drawing the SVGs without lag

**Branch:** `perf/svg-rendering` · **Spec:** F6 · **Decisions:** D40, D43.

## What was done

Martín saw lag in the list and the detail (2026-12-01). The review of both screens found that the "dream world" SVGs (54 to 236 paths each) were redrawn in full on every frame, since neither Impeller nor CanvasKit keeps drawings between frames, and that on Web `flutter_svg` parsed each SVG on the UI thread.

- **iOS and Android: SVGs as bitmaps.** `PokemonListImage` and the detail artwork use `RenderingStrategy.raster`: each SVG is drawn once into a bitmap at its size and reused. The detail passes the 276 dp size of the square, so the bitmap is not stretched. This also lightens the page transition and the Poké Ball opening, which draws the artwork twice.
- **Web: the browser draws the SVG.** `BrowserSvgImage` (`lib/app/browser_svg/`) downloads the SVG with `fetch` (the service worker keeps it, D38) and has the browser draw it into a bitmap at the size shown. The drawing runs on the browser's main thread, so `FramePacedQueue` lets one start per frame, newest first; a card that comes back on screen moves its drawing to the front, and a drawing that takes over 2 s fails, so its card shows the artwork and the next one runs. Downloads stay in parallel. The browser resizes the SVG while creating the bitmap; a browser that does not do that for SVG images gets it drawn on a canvas first. A failed download or drawing falls back to the official artwork, as before. Martín asked that the SVGs never block the UI, even if they appear later.
- **More compiled SVGs in memory on mobile.** `svg.cache.maximumSize` goes from 100 to 500 (`SvgCacheLimits`, set in `main`).
- **Fewer list rebuilds.** `_PokedexBody` selects only the status, the items and the failure; the next-page status, which changes twice per page mid-scroll, no longer rebuilds the cards.

`vector_graphics` and `web` become direct dependencies; both already came with other packages, at the same versions.

## How it was verified

| Check | Result |
|---|---|
| `make check` | Passes: app 356, client 77, cache 33, repository 62 |
| New tests | SVG drawn as a bitmap in the list and, at the size of the square, in the detail; on Web, the browser's image at the size in pixels, without `flutter_svg`, and the artwork when it fails, in the list and in the detail; off Web the browser path is not used; `FramePacedQueue` runs one job per frame, newest first, and goes on after an error; `BrowserSvgImage` equality. The bitmap and rebuild tests fail without the change |
| Image samples | 8 SVGs and 3 animated webp downloaded on 2026-12-01: SVGs of 14 to 77 KB with 54 to 236 paths; webp of 512 × 512 with 34 to 192 frames, 0.9 to 3.9 MB |
| SVG parsing cost | `flutter_svg`'s compiler on the 8 SVGs: 0.6 to 3.6 ms native, 1.4 to 6 ms compiled to JavaScript. Chrome drawing the same SVGs: about 1 ms of main thread each |
| Web, release build, Chrome | The list shows the SVGs drawn by the browser, sharp at 2x (screenshot after scrolling to #372). Headless Chrome, 1280 × 900 at 2x, CPU slowed down 4x, 6 s of fast scrolling, three runs per build: frames over 20 ms 99-142 on `main` and 60-64 on the branch; 99th percentile 67-100 ms and 33 ms; longest frame 117 ms and 67 ms; long tasks 3-11 and 3. Without the slowdown, neither build drops frames on this Mac |
| Opening a detail on Web | Same setup, opening #1 from the list. First detail of the session: two long tasks of 50 to 130 ms (with the CPU 4x slower), right after the tap and when the data arrives. Opening #1 again, or opening #2 after #1 (data never loaded, code already run): no long task and one frame over 20 ms. Blocking the animated model or preloading the Poké Ball image changed nothing measurable, so the cost is code and drawing done for the first time; it was left as is |
| Device profile | **Not done**: no phone was connected. The mobile gain is inferred, not measured |

## What was left out

- **Safari and Firefox:** not run. The canvas path, used by browsers that do not resize an SVG image into a bitmap, was not run either.
- **First detail of the session on Web:** one or two slow frames, measured above; later openings are smooth.

- **Detail animated model (D41):** 512 × 512 webp of up to 192 frames and 3.9 MB. On Web, blocking it did not change the opening; on mobile, to be checked in a profile.
- The frames still over 20 ms on the slowed-down Web run were not traced; candidates are the arrival of each page (three long tasks of about 70 ms remain) and the software GPU of headless Chrome.
- Minor candidates, only if a profile points at them: the header title scaling while it collapses, the `Opacity` widgets of the header, one `ClipRRect` per card, a `RepaintBoundary` around the stat bars.
- Debug builds parse each SVG on the UI thread on mobile too (`flutter_svg` runs its isolate work inline in debug), so lag must be judged with `fvm flutter run --profile`.

### Fixes during the PR review

| Finding | Fix |
|---|---|
| A drawing that never ends would stop every later SVG on Web | 2 s limit per drawing: it fails, its card shows the artwork, the queue goes on. Tested |
| After a fast fling, cards scrolled back to waited behind drawings of cards already gone | A card that resolves its image again moves its drawing to the front (`promote`). Tested. Downloads are still not cancelled (D43) |
| Only Chrome checked; Safari and Firefox have had gaps resizing SVG images into bitmaps | Canvas fallback when the browser rejects it; "only Chrome" recorded in D43 |
| The bitmap was not closed if the engine rejected it | Closed on that error |
| A failed browser SVG stayed pending in Flutter's image cache, preventing retries | Evict the failed key so a later resolve starts a new load. Tested |
| A drawing that finished after its timeout leaked its image | The queue accepts an `onDiscard` callback; the browser rasterizer disposes late images. Tested, including preservation of results delivered before the timeout |
| Small doc and test points (`isBusy` doc, artwork doc on Web, groups per method in the provider test, natural size of the image) | Fixed or documented |
| Code commits typed `fix:` rather than `perf:` | Kept: `perf:` is not among the types of the `sdd` flow |

## Real effort

- Agent execution: about 1 h 30 min (investigation, measurements and implementation).
- Human work: direction and review by Martín (to be completed).

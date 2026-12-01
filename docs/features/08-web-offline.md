# Delivery 8 — Full offline on Web

> Historical delivery note. The local packages were later moved to `lib/data/` and their tests to `test/data/`; current commands are `make check`, `make test-web` and `make build-web`. See [delivery 19](19-inline-data-packages.md).

**Branch:** `feat/web-offline` · **Spec:** F3 (Scope on Web, Images), optional P4, S3 · **Decisions:** D6, D18, D38.

## What was done

- **`web/pokedex_sw.js`:** hand-written service worker, no dependencies.
  - **The app** (same origin): network first, revalidating against the server; without network, the saved copy. Every navigation without network receives the saved `index.html`.
  - **Flutter engine and fallback font** (`www.gstatic.com/flutter-canvaskit/`, `fonts.gstatic.com`): cache first.
  - **Images** (`raw.githubusercontent.com/PokeAPI/sprites/`): cache first, with a target of 2,000 (D18); cleanup deletes the oldest in batches, so this is not a strict cap.
  - Other origins are requested with CORS. Only readable 200 responses are saved: no opaque ones.
  - **`pokeapi.co` is not intercepted.** The data stays in IndexedDB, handled by the repository.
  - Versioned caches (`pokedex-app-v1`, `-engine-v1`, `-images-v1`). On activation it deletes those of another version and takes control immediately.
- **`web/flutter_bootstrap.js`:** own bootstrap. It does not register Flutter's `flutter_service_worker.js` (which unregisters the page's worker) and registers ours. On the first visit, or when the worker changes, it sends the worker the list of what is already loaded so it can save it: there is no file list to maintain. It is not registered in `flutter run`.
- **`lib/`:** only the comment in `lib/app/image_cache.dart`. `packages/` unchanged.

## How it was verified

Build `fvm flutter build web --release`, local static server, headless Chrome 158 driven through the DevTools protocol (temporary script, outside the repo). Viewport of 1280 × 900, real API.

| # | Check | Result |
|---|---|---|
| 1 | First visit with network | Worker `activated` and controlling the page. Caches: 16 app files, 3 engine files (`canvaskit.js`, `canvaskit.wasm`, Roboto) |
| 2 | Scroll the list and Pikachu's detail; then DevTools "Offline", server off and reload | The app starts: 24 of 24 sprites served by the worker, no failed request |
| 2b | The same in a new Chrome process without DNS (`--host-resolver-rules`), server off | Document, 13 own files and 3 engine files served by the worker. 108 sprites seen, 108 served. The detail opens with its artwork, with no requests to the API |
| 3 | Direct URL `/#/pokemon/25` without network, new tab | Full detail with artwork; no failed request |
| 4 | `/#/pokemon/150` (not visited) without network | App state "Not in your saved Pokédex" with "Retry" |
| 5 | With network, server with a modified `index.html` | The page and the cache have the new version; the server received `index.html`, `main.dart.js` and `flutter_bootstrap.js`. A new detail loads |
| 6 | Requests to `pokeapi.co/api` | 11 responses, 0 marked as served by the worker; 0 API URLs in the caches |
| — | Cap with a test copy (60 images) | 60 or 61 remained; the first saved were deleted |
| — | Version `v2` in a test copy | One reload: `v1` caches deleted and `v2` complete |
| — | `make check` | Passes with the main branch merged in: app 272, client 71, cache 33, repository 51 |

In point 2b, 12 sprites never seen showed the placeholder, as F3 defines. The test scroll requested 9 list pages, not 2: the script scrolled about 13,000 dp. A separate test with the real Cubit at 1280 × 900 confirmed that "load more" requests one page every 1,600 dp of scroll, without chaining requests. Screenshots and `results.json` in `build/qa/` (ignored by git).

### Fixes during the PR review

Tested in headless Chrome against the release build, with a server that redirects, fails or cuts off on demand.

| Finding | Fix | Result |
|---|---|---|
| Navigating to another site file (`/version.json`) overwrote the saved `index.html` | Only the app document uses the shell key | The shell stays the HTML; without network the app opens |
| A navigation redirected by the server (`/index.html` → `/`) failed with `ERR_FAILED` | The redirect is returned to the browser | Ends at `/` with the app loaded |
| The image cap was not applied if the browser stopped the worker between batches | The first write after each start also cleans up | With cap 60 and four batches of 45: 69, 104, 104, 104 (before 69, 114, 159, 204) |
| A server 503 did not use the saved copy | 5xx responses fall back to the cache | `main.dart.js` with 503 is served from the cache |
| More than 40 fallback fonts could push out the engine | Own cache for fonts; the engine has no cap | No test of its own: today the app requests a single font |

Declared in D38, not fixed: the mix of builds if the network drops halfway through a load, and the first visit closed before drawing.

## What was not verified

- Safari, Firefox and a real phone. Nor the app installed as a PWA.
- A real host with HTTPS and its cache headers, nor a `--base-href` other than `/`.
- Cleanup around the 2,000-image target (tested with 60) and the behavior with full storage.
- A slow network: network first has no timeout toward the cache.

## Out of this delivery

- Persistent storage (`navigator.storage.persist()`) and a new-version notice.
- Automated tests for the worker: there is no JS infrastructure in the repo.

## Actual effort

| Type | Time |
|---|---|
| Automatic agent execution | 2026-12-01 (`date`, -03): implementation from 11:01 to 11:13; then the PR review and its fixes, until 13:01 |
| Human work (direction and review) | To be filled in by Martín |
| Waiting | Three web builds (about 25 s each) and the Chrome runs |

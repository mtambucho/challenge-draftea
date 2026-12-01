# Delivery 10 — SVG image in the list

> Historical delivery note. The local packages were later moved to `lib/data/` and their tests to `test/data/`; current commands are `make check`, `make test-web` and `make build-web`. See [delivery 19](19-inline-data-packages.md).

**Branch:** `feat/list-svg-artwork` · **Spec:** F1 (Content), F3 (Images), section 4 (Images on Web) · **Decisions:** D2, D18, D28, D40.

## What was done

- **`pokemon_repository`:** `PokemonListItem` exposes `imageUrl` (the "dream world" SVG) and `fallbackImageUrl` (the official artwork) instead of `spriteUrl`. Each URL is built in one function, from the id, with no requests to the API.
- **`lib/app/cached_svg_loader.dart`:** an `SvgLoader` that reads the SVG through the app image cache on iOS and Android (`getSingleFile` of the D18 `CacheManager`), so an SVG already seen shows without network. On Web it uses `flutter_svg`'s network loader, and the service worker keeps the file (D38).
- **`PokemonListImage`** replaces `PokemonSprite`: the SVG in a 120 dp square; if it fails (a 404 or no network), the official artwork through `cached_network_image`, decoded at its size on mobile; without either, the placeholder. Decorative, out of the screen reader.
- **Card:** the image rests right on `#025`, aligned to the bottom of its 150 dp area and 8 dp down into the label padding, with no clipping (D28). The sprite size tokens, no longer used, were removed.
- **New dependency:** `flutter_svg` 2.5.1.

## How it was verified

| Check | Result |
|---|---|
| `make check` | Passes, on `main` with #16: app 303, client 71, cache 33, repository 61 |
| New tests | URL of each image; the SVG is drawn when it loads; the artwork, through the image cache, when it fails; out of the screen reader; the loader reads through the cache manager, fails on a 404 and compiles each URL once; the image stays inside its area and above the label |
| Release build in headless Chrome, 400 × 860 at 2× and 1280 × 860 | Sharp SVGs at 2 and 6 columns, centred, above the label |
| Same build, DevTools offline and reload | The 10 SVGs on screen were served by the service worker; the list shows them |

## What was left out

- **Not verified on a device:** the airplane mode check on iOS and Android (section 7, "Mobile, persistence"). The loader tests cover the cache logic with a mocked `CacheManager` (a valid saved SVG, one past its `max-age` with no network, one never saved, a 404), not the real file cache on a phone.
- The fallback to the artwork was checked in tests, not on screen: the ids without an SVG are far down the list.
- The animated image of the detail is the next PR.

## Real effort

- Agent execution: about 40 minutes (code, tests, screenshots and docs), plus the earlier analysis of the API images.
- Human work: direction and review by Martín (to be completed).

## Fixes after the PR review (in PR #18)

| Finding | Fix |
|---|---|
| On mobile, a seen SVG stopped loading offline 5 minutes after its download: `getSingleFile` downloads again once the file is past its `max-age`, and GitHub sends `max-age=300` | `CachedSvgLoader` reads `getFileFromCache` first and uses the saved file even if stale, refreshing it in the background; only an SVG never saved waits for `downloadFile` |
| `CachedSvgLoader` had no `==`: each rebuild of a card (hover, focus) loaded the SVG again, and for the ids with no SVG it asked for the 404 again | `==` and `hashCode` on the URL and the cache manager |
| Card and list tests built the real loader, with cache and network | `test/flutter_test_config.dart` gives every test a local SVG loader |

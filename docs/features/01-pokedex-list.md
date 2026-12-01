# Delivery 1 — List

> Historical delivery note. The local packages were later moved to `lib/data/` and their tests to `test/data/`; current commands are `make check`, `make test-web` and `make build-web`. See [delivery 20](20-inline-data-packages.md).

**Branch:** `feat/pokedex-list` · **Spec:** F1; F3 (only errors and texts); F5 (components that this screen introduces).

## What was done

- **`pokemon_api_client`:** `PokemonApiClient.getPokemonList` (`GET /pokemon?limit&offset`) with `dio`, 10 s timeouts for connecting and for receiving, and three errors of its own: no response, HTTP error and invalid format. The body is requested as text and decoded in the client, so that broken JSON is "invalid format" and not a transport failure. The parser validates types and required fields and extracts the id from the `url`.
- **`pokemon_repository`:** `PokemonListItem` (id, name, sprite URL built in a single function), `PokemonPage` (`items`, `hasMore`), the three repository errors (`PokemonNoResponseException`, `PokemonBadResponseException`, `PokemonNotFoundException`) and `fetchPage(offset, forceRefresh)`. It goes through the network only; `forceRefresh` already exists so that the cache of delivery 3 can plug in without changing the Cubit.
- **`lib/pokedex/`:** `PokedexCubit` and a `PokedexPage` that consumes the instance created in `App`, above `MaterialApp`. `PokedexView` has:
  - skeletons while loading the first page;
  - error with no data with "Retry", which tells "Can't reach the server" from "Our Pokédex took a tumble";
  - empty ("No Pokémon found");
  - "Loading more…" and "Couldn't load more" with "Retry" at the bottom, without losing the items;
  - pull-to-refresh, and a refresh button on Web with its progress indicator;
  - a non-blocking notice (snackbar) when the refresh fails.
- **Cubit concurrency:** there are never two page requests at once. The offset advances only after a successful load. There are no repeated ids. The end of the list is marked only by `next == null`. Each refresh increments a generation that invalidates the loads in progress. "Load more" during a refresh is ignored and not queued. After a page error, the load waits for "Retry": it does not retry on its own when scrolling.
- **`lib/design_system/`:**
  - new components: `SkeletonBox` (static), `PressableCard` (press, hover and keyboard focus with a lime ring of 3 dp at 3 dp from the edge), `StateView`, `PrimaryButton` and `ResponsiveSliverGrid` (uses `AppBreakpoints.listColumns` and limits the content to 1280 dp);
  - new tokens: `focusRing`, `cardStroke`, `AppSizes`, and the styles `cardNumber`, `watermark`, `bodyStrong` and `caption`;
  - `DisplayFormat` for `#025` and capitalized names.
- **`main`** creates the client and the repository and injects them with `RepositoryProvider`.

## How it was verified

| Check | Result |
|---|---|
| `make check` | Passes: format with no changes, analysis with no issues. Tests: 85 for the app, 24 for the client and 10 for the repository |
| `flutter build web --release` | Builds |
| `flutter build apk --release` | Builds; the APK declares the `INTERNET` permission |
| App in headless Chrome (release build, real API) | Screenshots at 390, 700 and 1440 dp: 2, 4 and 6 columns, real sprites and content centered at 1280 dp on 1440. With `pokeapi.co` blocked, the screen shows "Can't reach the server" with "Retry" |
| Tests against mutations | Without the generation check and the deduplication, 4 Cubit tests fail |

- The fixtures are real responses from 2026-11-30, trimmed: page 0, the last page (`offset=1320`, `next: null`, ids 10324 to 10326) and a page that is missing a `url`.
- The screenshot at 700 dp showed that the 2x sprite overlapped the number on narrow cards. Fixed: the cell never goes below the 212 dp of the phone card. A test covers it.

## PR review

Martín and an independent, read-only agent reviewed the PR, with the `pr-review` skill. Fixed:

- **Internet permission on Android release.** It was only in the `debug` and `profile` manifests (inherited from delivery 0); a release build had no network. It was added to the main manifest.
- **Repeated refresh with no list.** While the first page was loading or in the error state, each click on the refresh button launched another request. Now that load is marked as a refresh and the following clicks are ignored. A test covers it.
- **Missing `next`.** The parser accepted a response without the `next` key as the last page and cut off pagination. Now it is a format error; `null` is still the end. A test with a real fixture without that key covers it.
- **Theme `bodyLarge`.** It had been changed to Inter 600 for a single title; that affected any Material widget that reads it. It went back to its value and the title uses `AppTextStyle.bodyStrong`.

Left as is, on purpose: a page load invalidated by a refresh is not cancelled on the network, only its response is discarded (the spec asks for that). Cancelling it with a `CancelToken` can be evaluated together with the cache.

## What was not verified

- It was not run on Android or iOS (neither device nor simulator). For Android the release APK was built; iOS was not built in this delivery.
- In Chrome, scrolling to the next page, pull-to-refresh, hover and the keyboard were not tried by hand. Widget tests cover those behaviors, not a test in the browser.
- Text at 200 %, a real screen reader and landscape: these belong to delivery 4.

## Decisions made in this delivery

None changes the spec. They are proposed for `decisions.md` if Martín sees fit.

- **A single `retry()` in the Cubit.** It retries what failed: the first page or the next one, always with the same offset.
- **After a page error there is no automatic retry when scrolling.** This way the footer does not flicker between error and loading with no network.
- **List state as one class, not `sealed`.** Items survive page errors and refreshes, so all states carry the same data (CLAUDE.md asks for `sealed` only when they differ).
- **A 404 in the list is shown as "server error".** "Not found" belongs to F2. The repository still translates the 404 to `PokemonNotFoundException`, uniformly.
- **Refresh with no visible list** (loading or in error): restarts the load of the first page with skeletons and invalidates the previous one. It is marked as a refresh, so repeated clicks are ignored until it finishes.
- **Empty text:** "This patch of grass is empty. Refresh to check again." The design said "Pull down", which does not apply on Web.
- **Texts at the bottom and in the refresh notice** tell "no response" from "server error", as F3 asks for errors, and none says "Offline".
- **No animations:** the image does not fade (`fadeInDuration: 0`); press and hover change color and border, with no scale or shift (that is P7).
- **Large header, fixed, scrolling with the content.** The collapse is P6.
- **Grid cell:** 173 × 212 ratio with a minimum height of 212 dp.

## Out of this delivery

Cache and persistence (delivery 3), router and detail (delivery 2), animations (polish), visible scrollbar and large text verification (delivery 4).

## Actual effort

| Type | Time |
|---|---|
| Automatic agent execution | About 16 minutes of wall-clock time (16:09 to 16:25 on 2026-11-30), including the builds and the screenshots |
| Human work (review of this delivery) | To be filled in by Martín |
| Waiting | To be filled in |

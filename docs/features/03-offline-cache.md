# Delivery 3 — Offline and cache

> Historical delivery note. The local packages were later moved to `lib/data/` and their tests to `test/data/`; current commands are `make check`, `make test-web` and `make build-web`. See [delivery 19](19-inline-data-packages.md).

**Branch:** `feat/offline-cache` · **PR:** #5 (the whole delivery, in two stages) · **Spec:** F3; the "offline" state of F1 and F2.

## What was done

**Stage 1 — `packages/pokemon_cache/`** (no Flutter and no dependency on the repository):

- Two separate `sembast` stores: pages by offset (`{id, name}`, `hasMore`, `fetchedAt`) and details by id (opaque `fields`, `fetchedAt`). Read, write and delete per entry, `clear` in one transaction and `close`.
- `PokemonCache.open(directory:)`: file on mobile and IndexedDB on Web, with a conditional import; on Web the directory function is never called (D25). `openInMemory()` for tests and as a fallback (D26).
- `schemaVersion = 1`: if the saved version differs, everything is deleted on open (D17).
- Failures come out as `PokemonCacheException`. A malformed entry, one that is not a map or one with an out-of-range date is read as absent.

**Stage 2 — integration:**

- **`PokemonRepository`**, cache-first with a 24 h TTL. It returns `Fetched<T>`: the data, whether it came from the cache (`isFromCache`) and, if it is saved data that could not be updated, the failure (`staleBecause`).
  - Fresh data: does not use the network.
  - Stale or missing data: goes to the network with a total timeout of 10 s, which adds to the connect and receive timeouts of the client.
  - If the network fails for any reason except a 404 (no response, HTTP error, invalid response), it returns the saved data even if it is stale.
  - `forceRefresh` goes to the network even if the data is fresh. If it fails, it also returns the saved data marked: with a list on screen, the Cubit treats it as a failed refresh and keeps the list; with no list, it shows it with the notice.
  - A 404 on the detail deletes the entry and throws "not found".
  - If the cache fails on read, it is treated as missing data; if it fails on write or delete, it is ignored.
  - In this delivery each request was numbered when it started (removed on 2026-12-01, D36). An older one does not write or delete a key that a newer one already saved: a load replaced by a refresh does not overwrite the new page, and a detail deleted by a 404 does not come back.
  - The detail is saved as `fields` (`CacheMapping`), with the numbers read as `num`.
- **`NetworkStatus`** (`lib/app/`, `connectivity_plus`; on Web, `navigator.onLine`). Both Cubits query it only after a no-response failure. It answers "offline" only if the system reports no network at all; if it cannot query, it answers that there is a network.
- **Cubits:**
  - List: `PokedexFailure.offline` and the `PokedexSavedData` notice (`offline` / `couldNotUpdate`). Any saved page sets it and a successful refresh removes it. If a page arrives from the network (not from the fresh cache), "offline" becomes "couldn't update".
  - Detail: `PokemonDetailFailure` and `PokemonDetailSavedData`.
  - The refresh generation is checked again after querying the network.
- **Views:**
  - "No signal in the tall grass" and "Not in your saved Pokédex" states, with the texts, the `cloud_off` icon and the info color from the design.
  - Amber `NoticeBanner`, with the measurements of the design banner, with "Offline — showing saved data" or "Showing saved data — couldn't update".
  - "You're offline." at the bottom and in the failed refresh notice.
- **Mobile images:** `CacheManager` with 2,000 files and 30 days for the sprite and the artwork; on Web, the browser one (D6, D18).
- **`main`:** opens the cache with `path_provider`, creates `NetworkStatus` and uses the in-memory cache if the database does not open (D26).
- **`StateView`:** the message `ConstrainedBox(maxWidth: 290)` did not limit the width when measuring the intrinsic height. `SliverFillRemaining` left the state 44 px shorter and it overflowed when it did not fit on screen, for example in landscape. Now a dedicated box, `_MaxWidthBox`, solves it, with a test that failed before.

## How it was verified

| Check | Result |
|---|---|
| `make check` | Passes: format, analysis and tests (app 156, client 71, cache 33, repository 53) |
| `fvm dart test -p chrome` in `pokemon_cache`, dart2js and dart2wasm | 31 in each, 3 against real IndexedDB. It is not in `make check` |
| Mutations in the repository and the Cubit | Tests fail when changing `<` to `<=` in the TTL, when ignoring the future, when removing the delete on 404, when removing the timeout, when ignoring `forceRefresh`, when removing the generation check after querying the network, and when emitting after closing the detail |
| `flutter build web --release` and `build apk --release` | Build (51.7 MB APK) |
| Headless Chrome against the release build and the real API, through DevTools Protocol | See below |

In Chrome, with a new profile:

1. The first visit requests page 0. On reload, **there are no requests to the API**: the data comes from IndexedDB.
2. Detail 25 is opened (one request). With "Offline" emulated, 25 is shown with no requests and 1 shows "Not in your saved Pokédex".
3. With `Date.now` moved forward 25 h and `pokeapi.co/api` blocked, with network: the list and 25 show the notice "Showing saved data — couldn't update"; 4, not visited, shows "Can't reach the server".
4. With the clock moved forward and no network, 25 shows "Offline — showing saved data".

The screenshots were reviewed one by one. Everything was repeated after the review fixes, with a new profile.

## What was not verified

- It was not run on Android or iOS (neither device nor simulator); iOS was not built either. File persistence, native `connectivity_plus` and the image cache with no network are left for the manual QA of delivery 6.
- The image cache limit is verified with the constants and with the sprite using that `CacheManager`; the internal configuration of `flutter_cache_manager` is not accessible.

## Decisions made in this delivery

- **D25:** `pokemon_cache` opens the database. **D26:** if it does not open, the app uses the in-memory cache.
- `Fetched<T>` instead of adding cache state to the domain models. It changed the signature of `fetchPage` and `fetchPokemon`.
- The saved data notice of the list stays until a successful refresh; "offline" becomes "couldn't update" when a page from the network arrives again.
- Fallback on any failure except a 404, including 4xx such as a 429. F3 asked for only 5xx among the HTTP errors; Martín approved the change and F3 and D23 were updated.
- `crear-feature`, `pokeapi` and `pr-review` said the app never claims "Offline". They were adjusted to D19.
- "Can't reach the server" and the offline states share icon and color (those of the design for offline); the title and the text tell them apart.

## PR review (stage 1)

An independent agent with `pr-review` and a second review brought by Martín reviewed the PR. Nothing blocking. Fixed:

- `directory` on Web;
- records that are not maps;
- out-of-range dates;
- atomic `clear`;
- `ArgumentError`s as a failed `Future`.

## PR review (stage 2)

An independent agent with `pr-review`. Nothing blocking. Fixed:

- **Refresh during the first load:** it used `forceRefresh`, which did not fall back to the saved data. With the network not responding, it showed "Can't reach the server" (or, with no network, "nothing saved yet") even though there was a saved page. Now the repository also returns the saved data and the Cubit decides.
- **"Offline — showing saved data" did not go away when the network came back:** now it becomes "couldn't update" when a page arrives from the network.
- **Missing detail tests:** fallback on 5xx, failed cache read and closing while the network is queried. Three mutations that passed now fail.
- **Texts and style:** the design did define the support texts and the style of the offline states and of the banner (in `V2_List` and `V2_Detail`; the `V2_S_*` are empty). Those are used. A new token, `AppTextStyle.notice`.
- **D19 in the code and the skills:** the documentation of `PokemonNoResponseException` and the `pr-review` checklist.

Left as is:

- two generation checks in `refresh` that cannot be reached today (the `isRefreshing` guard prevents it); they stay as a defense;
- commit `09be00f` groups repository, Cubits and views: the repository signature change does not compile without adapting the Cubits, and it was already published.

## Martín's review (commit `255cb4f`)

Two reproducible findings, each fixed with a test that failed before:

- **A load invalidated by a refresh could overwrite the new cache:** the Cubit discarded its result, but the repository saved the old data as fresh for 24 h. Now writes are ordered by request.
- **A fresh cache page removed "Offline" with no network:** the absence of `staleBecause` was read as proof of connection. Now `Fetched` says whether the data came from the cache.

Also, with his approval, the fallback was widened to any failure except a 404 (F3 and D23).

## Actual effort

| Type | Time |
|---|---|
| Automatic agent execution | About 55 min of wall-clock time, on 2026-11-30: stage 1, 5 min (17:26 to 17:31); spec, rebase and PR, 3 min (18:51 to 18:54); review of stage 1 and fixes, 8 min (until 19:05); stage 2, 21 min (19:10 to 19:31); commits and PR, 2 min (19:48 to 19:50); review of stage 2 and fixes, 11 min (until 20:01). Plus a few minutes of prior reading of the spec, not measured |
| Human work (direction and review) | 20 min (Martín's figure) |
| Waiting | About 1 h 25 min: the rest between 17:20 and 20:02, mostly waiting for the merge of delivery 2 (17:31 to 18:50) and for approvals |

# Pokédex — Draftea technical challenge

A Flutter app for iOS, Android and Chrome using [PokéAPI](https://pokeapi.co/). Browse a paginated list, open a Pokémon's detail and revisit saved data offline.

<p>
  <img src="docs/screenshots/list-desktop.png" width="49%" alt="Pokédex list in six columns">
  <img src="docs/screenshots/detail-desktop.png" width="49%" alt="Pikachu detail, side by side">
</p>
<p>
  <img src="docs/screenshots/list-mobile.png" width="24%" alt="Pokédex list in two columns">
  <img src="docs/screenshots/detail-mobile.png" width="24%" alt="Pikachu detail, stacked">
</p>

List and detail in the Chrome release build, at 1440 dp wide (top) and 390 dp wide (bottom).

Sections 1 to 9 answer the questions of the brief, in its order.

## Run

Requires Flutter **3.50.1** (Dart 3.14), pinned in [`.fvmrc`](.fvmrc). No API key is needed. Install [FVM](https://fvm.app), then:

```sh
fvm install
make get
make run         # iOS simulator or connected Android/iOS device
make serve-web   # Web release build at http://localhost:8080 (needs python3)
```

`make serve-web` is the way to try the Web app: it is the build a user gets. `make run-web` opens the debug build in Chrome, for development; it is slower, has no offline support and prints framework diagnostics to the terminal.

For iOS, install Xcode and start a simulator with `open -a Simulator`. A physical iPhone also needs a signing team in `ios/Runner.xcworkspace`. Android requires the Android SDK and a running emulator or connected device. Use `fvm flutter devices` and `fvm flutter run -d <device-id>` to select a device.

Without FVM, install Flutter 3.50.1 and add `FLUTTER=flutter DART=dart` to each `make` command.

**Web offline:** the service worker is enabled in release builds, not `flutter run`. Open the app from `make serve-web` online once, then reload offline.

**Checks:** `make check` (format, static analysis and VM tests), `make test-web` (IndexedDB tests in Chrome) and `make build-web` (Web release build). CI runs all three on pull requests and `main`.

## 1. Architecture and scalability

```text
View → Cubit → Repository → API client / local cache
```

Feature folders (`lib/pokedex/`, `lib/pokemon_detail/`) over a shared data layer (`lib/data/`). Each layer depends only on the one below it and receives its dependencies through the constructor; [`main.dart`](lib/main.dart) is the only file that creates the clients.

Why it scales:

- **A new feature is a new folder** with its own Cubit and views, built from `lib/design_system/` components. It adds a route to the router and, when it needs new data, methods to the repository; the other features' Cubits and views stay untouched.
- **The data layer is plain Dart.** `lib/data/` imports no Flutter, so it is tested without a widget tree and can become its own package.
- **Each layer throws only its own errors.** The API and repository exceptions are `sealed` hierarchies, so a new failure case is a compile error wherever it must be handled; the cache has a single exception type.
- **Web is the same code.** Platform differences live in two places: where the database is stored ([`database_factory.dart`](lib/data/cache/platform/database_factory.dart), a file or IndexedDB) and how images are cached ([`pokemon_images.dart`](lib/images/pokemon_images.dart)). Layouts depend on the available width, never on the platform.

What it costs: the boundaries are folders in one package, so they are kept by review, not by the analyzer. `lib/app/` only composes: features and shared modules never import it. Before growing it I would move the domain models out of `data/repository/`.

## 2. Timebox trade-offs

Requirements, tests and documentation came first.

The work took about a day and a half, more than the one-day timebox, and that was a choice. The required scope (list, detail, offline cache, states and responsive layouts) was merged on the first day, in pull requests #1 to #8. I spent the extra time mostly on UX and UI, the first focus listed in the brief and the part I enjoy most: I wanted an app that is a pleasure to use, not just one that meets the requirements. That time went to the artwork reveal and the animated model in the detail and to showing saved data at once; the rest went to hardening, Web offline startup and device QA. My four-year-old was the first tester and would not give the phone back.

| Decision | Instead of | Cost accepted |
|---|---|---|
| List artwork URL built from the id | One detail request per card | Depends on the file layout of the sprites repository; a missing file shows a placeholder |
| Only the displayed detail fields are saved | The whole response | A new field means requesting saved details again |
| An incompatible schema change clears the cache | Migrations | Offline data is lost until visited again |
| Manual refresh reloads only the first page | Refreshing every page and the detail | Later pages can come from a cache up to 24 hours old |
| A hand-written service worker without automated tests, based on an approach I had used in a previous project | A tested offline layer | Covered by manual QA on the Chrome release build only |
| English and dark theme only | Translations and a light theme | Both are additive: one more ARB file, one more palette |
| Animations ignore the system reduce-motion setting | Honoring it | An accessibility gap; see [Pending](#9-pending) |

Left out entirely: search, favorites, species data and evolutions. The full list with rationale is in [docs/decisions.md](docs/decisions.md).

## 3. State and side effects

```text
gesture → View → Cubit method → repository stream → Cubit emits a state → View rebuilds
```

1. A view calls a Cubit method (`load`, `loadMore`, `refresh`, `retry`). It never calls the repository.
2. The Cubit listens to a repository stream of [`Fetched`](lib/data/repository/fetched.dart) results: the value and whether it is a saved copy. A stale entry gives the saved data first and then the outcome of the network request.
3. The repository is the only place with a cache policy, and it throws only its own three exceptions.
4. The Cubit turns results and errors into immutable `Equatable` states. Cubits emit states, never texts; the view maps a state to localized strings.

How coupling is avoided:

- Errors are translated at each boundary (`DioException` → API exception → repository exception → failure inside a state), so nothing above the repository knows the HTTP or storage library.
- Side effects have one owner each: HTTP in `lib/data/api/`, storage in `lib/data/cache/`, cache policy in `lib/data/repository/`, navigation in [`app_router.dart`](lib/app/app_router.dart). Scroll, focus and hover stay in the widget.
- The clock and the network timeout are injected, so the TTL is tested without waiting.

Pagination never runs two new page loads at once (a background revalidation of an already loaded page can overlap one), advances the offset only on success (a retry asks for the same page) and lets a refresh invalidate loads in flight.

## 4. Offline and cache

**What is saved.** List pages (`{id, name}` per item) and the displayed fields of visited details, with their fetch time, in Sembast: a file on mobile and IndexedDB on Web. Images use a disk cache on mobile and a service worker on Web, which also stores the app itself for offline startup.

**Versioning and invalidation.** Entries have a **24-hour TTL**. A [schema version](lib/data/cache/pokemon_cache.dart) clears the cache on an incompatible change. A saved entry that does not decode or fails validation is treated as missing. A detail that answers 404 is deleted.

**Cached against remote.**

| Situation | What happens |
|---|---|
| Saved and fresh | Served from cache, no network |
| Saved and expired | Shown at once and revalidated in the background; the new data replaces it in place, or the saved data stays with a notice |
| Nothing saved | Network; loading, then data or an error with retry |
| Manual refresh | Forces the network for the first page; the list stays visible |

Only a valid response can replace a saved entry. When requests for the same entry overlap, an older response cannot overwrite or delete an entry already changed by a later-started request. The app says "offline" only when the system reports no network; otherwise the message is that the server cannot be reached.

**Limitations.** Separate browser tabs are not coordinated. The operating system or the browser may evict cached images and storage. Web offline startup needs an earlier online visit and HTTPS or localhost.

## 5. Flutter Web

| Topic | Decision |
|---|---|
| Responsive | Layout by available width: 2, 4, 5 or 6 list columns and two detail layouts (stacked below 600 dp, side by side above). A phone in landscape gets the layout of its width; resizing keeps state and scroll |
| Navigation | `go_router`: the URL reflects the screen, browser back and forward work, a detail URL opens directly, and an invalid id or route shows "not found". Hash URLs, so any static host works without rewrite rules |
| Performance | The grid builds only the visible rows, so an image is requested when its card enters the screen. No detail request per card |
| Desktop interaction | Hover state on cards, an always-visible scrollbar, full keyboard use with a visible focus ring, and a refresh button because a mouse cannot pull to refresh |

| Limitation | Mitigation |
|---|---|
| Verified in desktop Chrome only | Run the manual checklist on Safari, Firefox and mobile Chrome; Playwright for a repeatable pass |
| The service worker has no automated tests | A small Playwright suite against the release build |
| Browser storage can be evicted | `navigator.storage.persist()` after the first successful load |
| List images are not decoded at display size as on mobile | A resizing image proxy or a smaller source |

## 6. Code quality

1. **Validation at the boundary.** [API parsers](lib/data/api/models/pokemon_list_response.dart) reject a malformed body before it reaches the UI, so no screen checks for a missing field.
2. **A closed set of errors, translated once.** [Repository exceptions](lib/data/repository/pokemon_repository_exception.dart) are a `sealed` hierarchy that isolates higher layers from HTTP and storage; [`FailureClassifier`](lib/failure/failure_classifier.dart) maps them with a `switch` the compiler checks.
3. **Bookkeeping as a small immutable class.** [`LoadedPages`](lib/pokedex/cubit/loaded_pages.dart) keeps pagination and deduplication out of the Cubit, with [its own tests](test/pokedex/cubit/loaded_pages_test.dart).

## 7. Testing

Tests follow where the rules are, in this order:

1. **Repository** — it holds the offline rules, the part with the most ways to be subtly wrong. It runs against a real in-memory Sembast database; only HTTP is mocked.
2. **Cubits** — pagination and refresh concurrency does not show up by using the app; every rule is a `blocTest`.
3. **Parsers** — the API is the least controlled input. Fixtures are taken from real responses.
4. **Cache** — also against real IndexedDB in Chrome, the one place where platforms differ.
5. **Widgets and navigation** — every state, the column count per width and 200% text.

Manual QA passed on a physical iPhone and Android phone and on the Chrome release build; see [docs/qa.md](docs/qa.md).

Tests I would add first:

1. **An integration test of the offline flow** (list → detail → no connection → relaunch). It would guarantee the main requirement across every layer at once; today it is covered layer by layer and by hand.
2. **A Playwright suite for the service worker.** It is the only code the offline requirement depends on that has no automated test.
3. **Golden tests** of each state at the four widths, to catch visual regressions that assertions miss.

## 8. Git

- One branch per change and a pull request to `main`, each describing what changed and how it was verified.
- Squash and merge: one commit per reviewed change, revertible on its own.
- [Conventional Commits](https://www.conventionalcommits.org) in English (`feat:`, `fix:`, `refactor:`, `docs:`…). Tests go in the same pull request as the code they cover.
- CI runs the three checks on every pull request.
- The subjects of the early merge commits were reworded afterwards to follow the convention; their content and dates did not change.

## 9. Pending

| # | Pending | How |
|---|---|---|
| 1 | Integration test of list → detail → offline restart | `integration_test` with a fake HTTP adapter injected in `main` and the real cache, run in CI |
| 2 | Reduce-motion support | One policy in the design system that every animated component reads to draw its final state directly, with a test per component |
| 3 | Refresh beyond the first page, and in the detail | On a successful refresh, delete the saved later pages so they are requested again on scroll; add a forced refresh to the detail stream behind a refresh action |
| 4 | Service-worker tests and other browsers | A Playwright suite against `build/web`; `navigator.storage.persist()` on first visit; the manual checklist on Safari and Firefox |
| 5 | Search by name | The list endpoint has no search: load the full index once, save it like a page and filter locally in a Cubit |

## More detail

- [Delivered behavior](docs/spec.md)
- [Implementation decisions and trade-offs](docs/decisions.md)
- [Manual QA](docs/qa.md)
- [Original design reference](design/README.md) — the specification describes the delivered behavior.

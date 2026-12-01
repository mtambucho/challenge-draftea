# Pokédex — Flutter technical challenge

A Flutter app for iOS, Android and Chrome backed by [PokéAPI](https://pokeapi.co/), with a paginated list, detail and offline access to saved data.

## Run

Flutter 3.50.1 is pinned in `.fvmrc`. Install FVM and run:

```sh
fvm install
make get
make run       # Android or iOS
make run-web   # Chrome
```

For Web offline testing, run `make build-web`, serve `build/web` over HTTPS or localhost (for example `python3 -m http.server 8080 --directory build/web`), visit once online, then reload offline. The service worker is not registered by `flutter run`.

## Architecture and state

The view sends actions to a Cubit, which calls the repository and emits immutable state. The repository coordinates `lib/data/api` (Dio and response validation) and `lib/data/cache` (Sembast). Dependencies are provided at startup; errors are translated at the boundary and UI strings stay in the localization layer. Feature folders, a shared design system and constructor injection keep responsibilities separate. Web uses the same feature code and IndexedDB through a platform-specific database factory.

## Offline and trade-offs

List pages and visited details are saved by offset and Pokémon id. Entries are fresh for 24 hours. Stale data is shown immediately while the network updates it; failures keep saved data with a notice and a detail 404 removes it. Valid remote data remains usable if cache writes fail. Schema versions clear incompatible entries. When requests for the same key overlap, the saved entry follows the latest-started request with a valid response or a detail 404, even if an older response arrives afterwards. Failed requests leave existing data available. Saved details are validated before use; corrupt entries are treated as missing, fetched again, and never used as offline fallback.

The list artwork URL is derived from the id, avoiding a detail request per card. Images use a disk cache on mobile; a service worker stores images and app resources on Web after an online visit. Browser or OS eviction may remove cached data. The animated detail image is not persisted. Web offline startup requires HTTPS or localhost and service-worker support.

The scope favors English, one dark theme and the fields displayed. Search, favorites and incompatible-cache migrations are omitted; on-demand refresh only reloads the first page. Web supports responsive layouts, keyboard focus and browser navigation. Known limitations include no persistent-storage request, no service-worker update notice and no support for the system reduced-motion setting.

## Code quality

- A closed [exception hierarchy](lib/data/repository/pokemon_repository_exception.dart) and a shared [failure classifier](lib/app/failure/failure_classifier.dart) distinguish offline from an unreachable server.
- [LoadedPages](lib/pokedex/cubit/loaded_pages.dart) keeps pagination bookkeeping and de-duplication outside the view.
- [main.dart](lib/main.dart) creates dependencies once; Cubits receive them rather than constructing clients.

## Verification

```sh
make check       # format, analysis and VM tests
make test-web    # cache tests in Chrome
make build-web   # release build
```

The suite covers parsing, cache policy, Cubits, widgets and navigation. The critical path — list, detail, offline relaunch with visited and unvisited data, retry and navigation — was verified by hand on the delivered build on a physical iPhone 13, a physical Xiaomi Poco X7 and the Chrome release build, and passed on all three; OS and browser versions and per-step evidence were not recorded. That manual pass is the only coverage of the service worker and a full offline restart, which the automated suite does not exercise. See [QA](docs/qa-mobile.md).

Priorities: add an end-to-end offline flow and service-worker tests; restore reduced-motion support; test additional browsers.

## Git, time and AI

The delivery history is reorganized into logical changes and does not preserve every development iteration. The brief sets a maximum of one day of effective development; preparation and some human review time were not recorded, so total compliance cannot be established from the available log.

An AI coding agent wrote code, tests and initial documentation under human direction. The author reviewed summaries and selected changes, but did not individually review every commit. Automated and agent reviews do not replace human review. See [spec](docs/spec.md) and [decisions](docs/decisions.md).

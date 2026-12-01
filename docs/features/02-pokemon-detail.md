# Delivery 2 — Detail and navigation

**Branch:** `feat/pokemon-detail` · **Spec:** F2; F3 (errors and texts); F5 (new components).

## What was done

- **Client:** `getPokemon(id)`, with `GET /pokemon/{id}/`. The parser extracts only id, name, height, weight, types by slot, the six stats, abilities with their hidden flag and artwork. It validates required fields, unique slots and the set of stats; it tells `null` artwork from a missing key. It ignores the other fields. **On 2026-12-01 three of those validations were removed (D35).**
- **Repository:** immutable `PokemonDetail` and `PokemonAbility`, unit conversion to m/kg and stats total; `fetchPokemon(id)` reuses the error translation of the list, including 404. Network only; the cache policy will go in here without changing the signature the Cubit uses.
- **Presentation:** Cubit with sealed states; Page with `BlocProvider(create:)` and a separate View. Loading with a static skeleton, recoverable errors with Retry, not found with a link to the list and no Retry, and a placeholder for null or failed artwork. Repeated loads and retries do not duplicate requests; a response that arrives after closing does not emit states.
- **Navigation:** `MaterialApp.router`, named routes and hash; detail is a child of the list. The list Cubit stays above the router. The card navigates with `goNamed`; going back from the detail always goes to the list. An invalid id and an unknown route show not found. The key by id recreates the Cubit when the Pokémon changes.
- **Design:** hero and content separated, stacked in one scroll; reusable type pill, static bar and placeholder with a dotted ring. Tokens were added for pill height, bar and the hero number typography.

## How it was verified

| Check | Result |
|---|---|
| `make check` | Passes: format with no changes, analysis with no issues; 117 app tests, 71 client tests, 17 repository tests |
| `fvm flutter build web --release` | Builds, including the Wasm dry run |
| `fvm flutter build apk --release` | Builds: 50.9 MB APK; Cupertino font warning from the Material stack, no error |
| Route mutation (`id <= 0` → `id < 0`) | The `/pokemon/0` test fails; validation restored and suite green |
| Artwork mutations (after the PR review) | Always showing the placeholder makes the two new tests with a URL fail; an empty `errorWidget` makes the failed-download test fail. Code restored |
| History in headless Chrome, release, 390 × 844 (after the review) | Scrolled list → card → browser back: list with the same scroll; forward: the same detail. App button: list with the same scroll. Direct load of `/#/pokemon/25` and app button: list |
| Headless Chrome, release and real API | Reviewed screenshots of `/#/pokemon/25`, `/6`, `/10264`, `/abc` and `/99999`; real artworks of Pikachu and Charizard, placeholder on 10264 and not found with no Retry on the last two |
| API blocked in Chrome | With `--host-resolver-rules="MAP pokeapi.co 127.0.0.1:9"`, it shows “Can't reach the server” and Retry |

The fixtures were downloaded with curl and trimmed: ids 25, 6 and 10264 (really null artwork); the invalid one is 25 without `stats`. The tests cover parser, mapping and each error, Cubit/retries, each visible state, navigation, keeping instance/items/page/scroll, and id change. The test at 390 × 844 and text at 200 % detected a placeholder overflow: the ring now yields space to the text; it passes with no overflow.

QA served with `python3 -I -m http.server` on 8765 and an iframe of **390 px** from 8766. Virtual budgets of 30,000 to 120,000 ms were tried; there were blank screenshots and others with artwork still loading. They were repeated and completed with Chrome headless DevTools and a real wait of 12 s. The final screenshots use a viewport of 500 × 1400 and an iframe of 390 × 1400. No overlaps observed; the long name and the weight of 10264 wrap without being cut off. Full logs, screenshots and local helper in `build/qa/pokemon-detail/` (ignored by git).

## What was not verified

- Keyboard on Web: history was tested with mouse events and `history.back()`/`history.forward()` through DevTools.
- Running on devices/simulators, iOS, landscape, screen reader and real keyboard. Android was only built.
- A real HTTP 5xx error in Chrome and artwork that fails on the network: the server error has a widget test, and the null placeholder and the failed-download one have a test.

## Decisions made in this delivery

None changes the spec. `docs/decisions.md` only adds the not found state to D22.

- **Strict parser on what is consumed:** six unique stats, types ordered by slot, non-negative integer units and artwork required but nullable. It avoids accepting incomplete data as a valid detail.
- **Cubit with sealed states and one load in progress:** the states carry different data; Retry only acts on recoverable errors. Router with a stable lifetime in `App` and a key by id to avoid reusing a previous detail.
- **Presentation:** measurements with one decimal; bars over 255, as in the design; hero and the rounded start of the sheet share the overlap area so the artwork is painted on top, without animating it. With large text, measurements and bars are stacked to avoid overflows.
- **New texts with no design reference:** “Pokémon not found”, “We couldn't find that Pokémon. Head back to the Pokédex to choose another.” and “Back to Pokédex”. They unify 404, invalid id and unknown route, with a clear way out to the list. They are recorded as the sixth difference in **D22**.
- **Back button with `goNamed`:** it meets “always goes to the list” and keeps the scroll, but adds an entry to the history. After using it, the browser back returns to the detail, like a link on any website. A `pop()` does not avoid it: `go_router` 18.1.5 also reports it as a new entry. Avoiding it would require calling `history.back()` with Web-only code and knowing whether the previous entry is the list; this is not done.
- **Rest of the texts:** detail error, Artwork unavailable, HEIGHT, WEIGHT, Base stats, Total, stat abbreviations, Abilities and Hidden come from the design and are centralized in the ARB; units are included in localized formats. The no-response error reuses the spec text. Remote types and abilities use `DisplayFormat.name`.

## Outside this delivery

Cache/persistence and network diagnosis (delivery 3), side-by-side layout (4) and own animations (5). No new endpoints or detail preloading.

## Actual effort

| Type | Time |
|---|---|
| Automatic agent execution | Start: 2026-11-30 17:21:58 -03 (`date`). End: 2026-11-30 17:39:43 -03 (`date`); about 18 minutes of wall-clock time, including reading, implementation, tests, builds and QA |
| Fixes after the PR review (agent) | Start: 2026-11-30 18:41:23 -03; end: 18:45:34 -03 (`date`). Includes the history test in Chrome, the artwork tests, D22 and the ARB. The earlier independent review was not measured |
| Human work (direction and review) | To be filled in by Martín; not measured by the agent |
| Waiting | Dependencies, builds and screenshots are included in the wall-clock time above; no separate measurement and no double counting |

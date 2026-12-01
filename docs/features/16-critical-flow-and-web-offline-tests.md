# Delivery 16 — Critical flow and Web offline, tested automatically

**Branch:** `test/critical-flow-and-web-offline` · **Spec:** F1 to F3, S3, section 7 (rows 6 and 7) · **Decisions:** D45 (and D38, updated).

The offline start on Web is a spec promise (F3, S3) that only the manual walkthrough of delivery 8 proved. This delivery keeps the promise and backs it with tests, and adds one test that crosses every layer of the app.

## What was done

- **Critical flow** (`test/flow/critical_flow_test.dart`): the app as `main` builds it (router, both Cubits, repository, cache, API client). Only the edges are fake: the `dio` transport (three Pokémon, same shape as the fixtures), connectivity, the clock and the images. Three cases:
  1. list → Pikachu → back, with exactly two requests;
  2. restart 25 h later in airplane mode: saved list and detail with "Offline — showing saved data", Charmander (never opened) in "Not in your saved Pokédex", then "Retry" loads it once the network is back;
  3. no response while the system reports Wi-Fi: "Can't reach the server", not "offline".
- **On a device:** `integration_test/critical_flow_test.dart` runs that same file (`make test-integration DEVICE=…`).
- **Service worker in Node** (`web_test/unit/`, 29 tests, `node:test` with no dependencies): `pokedex_sw.js` in a sandbox with caches and network in memory. It is part of `make check`.
- **Service worker in Chromium** (`web_test/e2e/`, Playwright, 3 tests): release build with the engine bundled, a local server the test can stop and redeploy, every other host unresolvable. Run with `make test-web-offline` and in a new CI job (`web-offline`).
- `dio` and `integration_test` as dev dependencies; `make check` now needs Node (22 or later).

## How it was verified

| Check | Result |
|---|---|
| `make check` | Passes: app 404 (3 new), client 77, cache 33, repository 62, worker 29 |
| `make test-web-offline` | 3 of 3. With `--repeat-each=10`: 30 of 30 |
| `make test-integration` on the iPhone 17 simulator (iOS 26.5) | 3 of 3 |
| Do the tests fail when the code is wrong? | Repository that does not save the detail: the offline flow case fails. Worker without the old-cache deletion (2 fail), without the 5xx fallback (1), without `no-cache` (1), caching the `.webp` (1). Bootstrap that registers a missing worker: the Chromium offline start fails |

During the Chromium test, the `v1` caches were still there just after the `v2` worker took over. That was timing: `activate` deletes them a moment later. The test waits for that, and fails if an old cache ever comes back.

## What was not verified

- The CI job itself: it runs for the first time on this PR.
- The Dart flow in a browser (it needs `chromedriver`, not installed) and on Android.
- Safari and Firefox: the Chromium test does not cover them.
- The engine from `gstatic.com` in a real browser: the end-to-end test uses the bundled engine, so that path is only covered by the units.

## Out of this delivery

- Goldens of the states (spec, section 9, item 2).
- Running the flow in CI on an emulator or a browser.

## Real effort

| Type | Time |
|---|---|
| Automatic agent execution | 2026-12-01 (`date`, -03): from 16:08 to 16:25 |
| Human work (direction and review) | To be filled in by Martín |
| Waiting | Two web builds (about 26 s), two simulator runs (about 40 s with the Xcode build), the Chromium download (100 MB) |
